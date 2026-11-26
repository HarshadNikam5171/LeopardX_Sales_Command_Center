public with sharing class TeamPerformanceController {

    // Wrapper: holds the performance values for one salesperson.
    public class PerformanceRow {
        @AuraEnabled public Id employeeId { get; set; }
        @AuraEnabled public String employeeName { get; set; }
        @AuraEnabled public Decimal wonRevenue { get; set; }
        @AuraEnabled public Integer wonDeals { get; set; }
        @AuraEnabled public Decimal pipelineAmount { get; set; }
        @AuraEnabled public Decimal approvedTarget { get; set; }
        @AuraEnabled public Decimal achievementPercent { get; set; }

        public PerformanceRow(Id employeeId, String employeeName) {
            this.employeeId = employeeId;
            this.employeeName = employeeName;
            this.wonRevenue = 0;
            this.wonDeals = 0;
            this.pipelineAmount = 0;
            this.approvedTarget = 0;
            this.achievementPercent = 0;
        }
    }

    // Determine the current user's team using the Salesforce role hierarchy.
    private static Set<Id> getTeamUserIds() {

        // Always include the current logged-in user.
        Set<Id> teamUserIds = new Set<Id>{ UserInfo.getUserId() };

        // Get the current user's role.
        User currentUser = [
            SELECT Id, UserRoleId
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];

        // Users without a role can see only their own records in this logic.
        if (currentUser.UserRoleId == null) {
            return teamUserIds;
        }

        // Start from the current user's role.
        Set<Id> teamRoleIds = new Set<Id>{ currentUser.UserRoleId };
        Set<Id> frontierRoleIds = new Set<Id>{ currentUser.UserRoleId };

        // Retrieve role relationships.
        Map<Id, UserRole> roleMap = new Map<Id, UserRole>([
            SELECT Id, ParentRoleId
            FROM UserRole
        ]);

        // Find all descendant roles recursively.
        while (!frontierRoleIds.isEmpty()) {

            Set<Id> nextFrontier = new Set<Id>();

            for (UserRole role : roleMap.values()) {
                if (role.ParentRoleId != null &&
                    frontierRoleIds.contains(role.ParentRoleId) &&
                    !teamRoleIds.contains(role.Id)) {

                    teamRoleIds.add(role.Id);
                    nextFrontier.add(role.Id);
                }
            }

            frontierRoleIds = nextFrontier;
        }

        // Find active users assigned to the current role and descendant roles.
        for (User employee : [
            SELECT Id
            FROM User
            WHERE UserRoleId IN :teamRoleIds
              AND IsActive = true
        ]) {
            teamUserIds.add(employee.Id);
        }

        return teamUserIds;
    }

    // Retrieve current-month performance for the current user's hierarchy.
    @AuraEnabled(cacheable=true)
    public static List<PerformanceRow> getTeamPerformance() {

        Date monthStart = Date.today().toStartOfMonth();
        Date monthEnd = monthStart.addMonths(1).addDays(-1);

        // Resolve users within the current user's hierarchy.
        Set<Id> teamUserIds = getTeamUserIds();

        Map<Id, Decimal> revenueMap = new Map<Id, Decimal>();
        Map<Id, Integer> wonCountMap = new Map<Id, Integer>();
        Map<Id, Decimal> pipelineMap = new Map<Id, Decimal>();
        Map<Id, Decimal> targetMap = new Map<Id, Decimal>();

        // Aggregate Closed Won revenue and deal count.
        for (AggregateResult result : [
            SELECT OwnerId ownerId,
                   SUM(Amount) revenue,
                   COUNT(Id) dealCount
            FROM Opportunity
            WHERE StageName = 'Closed Won'
              AND CloseDate >= :monthStart
              AND CloseDate <= :monthEnd
              AND OwnerId IN :teamUserIds
            GROUP BY OwnerId
        ]) {
            Id employeeId = (Id) result.get('ownerId');

            revenueMap.put(employeeId, (Decimal) result.get('revenue'));
            wonCountMap.put(employeeId, (Integer) result.get('dealCount'));
        }

        // Aggregate open pipeline for the current month.
        for (AggregateResult result : [
            SELECT OwnerId ownerId,
                   SUM(Amount) pipeline
            FROM Opportunity
            WHERE IsClosed = false
              AND CloseDate >= :monthStart
              AND CloseDate <= :monthEnd
              AND OwnerId IN :teamUserIds
            GROUP BY OwnerId
        ]) {
            Id employeeId = (Id) result.get('ownerId');
            pipelineMap.put(employeeId, (Decimal) result.get('pipeline'));
        }

        // Aggregate approved targets belonging to team employees.
        for (AggregateResult result : [
            SELECT Target_Employee__c employeeId,
                   SUM(Target_Amount__c) targetAmount
            FROM Sales_Target__c
            WHERE Target_Status__c = 'Approved'
              AND Target_Month__c >= :monthStart
              AND Target_Month__c <= :monthEnd
              AND Target_Employee__c IN :teamUserIds
            GROUP BY Target_Employee__c
        ]) {
            Id employeeId = (Id) result.get('employeeId');
            targetMap.put(employeeId, (Decimal) result.get('targetAmount'));
        }

        // Combine employees found in revenue, pipeline or target data.
        Set<Id> employeeIds = new Set<Id>();
        employeeIds.addAll(revenueMap.keySet());
        employeeIds.addAll(pipelineMap.keySet());
        employeeIds.addAll(targetMap.keySet());

        // Include team members with no activity, so zero-value rows appear.
        employeeIds.addAll(teamUserIds);

        // Fetch employee names.
        Map<Id, User> employeeMap = new Map<Id, User>([
            SELECT Id, Name
            FROM User
            WHERE Id IN :employeeIds
              AND IsActive = true
        ]);

        List<PerformanceRow> performanceList =
            new List<PerformanceRow>();

        // Build one performance row per team member.
        for (Id employeeId : employeeIds) {

            User employee = employeeMap.get(employeeId);

            if (employee == null) {
                continue;
            }

            PerformanceRow row = new PerformanceRow(
                employeeId,
                employee.Name
            );

            row.wonRevenue = revenueMap.containsKey(employeeId)
                ? revenueMap.get(employeeId) : 0;

            row.wonDeals = wonCountMap.containsKey(employeeId)
                ? wonCountMap.get(employeeId) : 0;

            row.pipelineAmount = pipelineMap.containsKey(employeeId)
                ? pipelineMap.get(employeeId) : 0;

            row.approvedTarget = targetMap.containsKey(employeeId)
                ? targetMap.get(employeeId) : 0;

            // Calculate individual achievement only when target exists.
            if (row.approvedTarget > 0) {
                row.achievementPercent =
                    (row.wonRevenue / row.approvedTarget) * 100;
            }

            performanceList.add(row);
        }

        // Sort employees by Closed Won revenue, highest first.
        performanceList.sort(new RevenueComparator());

        return performanceList;
    }

    // Sort performance rows in descending revenue order.
    public class RevenueComparator implements Comparator<PerformanceRow> {
        public Integer compare(PerformanceRow a, PerformanceRow b) {
            if (a.wonRevenue > b.wonRevenue) {
                return -1;
            }
            if (a.wonRevenue < b.wonRevenue) {
                return 1;
            }
            return 0;
        }
    }
}