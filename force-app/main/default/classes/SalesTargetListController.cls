
public with sharing class SalesTargetListController {

    // Wrapper class for LWC display
    public class TargetPerformanceRow {

        @AuraEnabled public Id recordId { get; set; }
        @AuraEnabled public String recordName { get; set; }
        @AuraEnabled public Id targetEmployeeId { get; set; }
        @AuraEnabled public String employeeName { get; set; }
        @AuraEnabled public Date targetMonth { get; set; }
        @AuraEnabled public Decimal targetAmount { get; set; }
        @AuraEnabled public String targetStatus { get; set; }
        @AuraEnabled public String notes { get; set; }
        @AuraEnabled public Decimal achievement { get; set; }
        @AuraEnabled public Decimal achievementPercentage { get; set; }
        @AuraEnabled public Decimal targetGap { get; set; }
        @AuraEnabled public String recordUrl { get; set; }

        // Copy Sales Target record data into wrapper
        public TargetPerformanceRow(Sales_Target__c targetRecord) {

            recordId = targetRecord.Id;
            recordName = targetRecord.Name;
            targetEmployeeId = targetRecord.Target_Employee__c;
            employeeName = targetRecord.Target_Employee__r.Name;
            targetMonth = targetRecord.Target_Month__c;
            targetAmount = targetRecord.Target_Amount__c;
            targetStatus = targetRecord.Target_Status__c;
            notes = targetRecord.Notes__c;
            recordUrl = '/' + targetRecord.Id;

            achievement = 0;
            achievementPercentage = 0;
            targetGap = targetRecord.Target_Amount__c == null
                ? 0
                : targetRecord.Target_Amount__c;
        }
    }

    // Fetch recent targets
    @AuraEnabled(cacheable=true)
    public static List<Sales_Target__c> getRecentTargets() {

        return [
            SELECT Id, Name, Target_Employee__c, Target_Employee__r.Name,
                   Target_Month__c, Target_Amount__c, Target_Status__c, Notes__c
            FROM Sales_Target__c
            ORDER BY Target_Month__c DESC
            LIMIT 100
        ];
    }

    // Fetch targets and calculate monthly achievement
    @AuraEnabled(cacheable=true)
    public static List<TargetPerformanceRow> getTargetPerformance() {

        List<Sales_Target__c> targetRecords = [
            SELECT Id, Name, Target_Employee__c, Target_Employee__r.Name,
                   Target_Month__c, Target_Amount__c, Target_Status__c, Notes__c
            FROM Sales_Target__c
            ORDER BY Target_Month__c DESC
            LIMIT 100
        ];

        List<TargetPerformanceRow> results =
            new List<TargetPerformanceRow>();

        Set<Id> employeeIds = new Set<Id>();

        Date minDate;
        Date maxDate;

        // Collect employee IDs and date range
        for (Sales_Target__c targetRecord : targetRecords) {

            results.add(new TargetPerformanceRow(targetRecord));

            if (targetRecord.Target_Employee__c != null &&
                targetRecord.Target_Month__c != null) {

                employeeIds.add(targetRecord.Target_Employee__c);

                Date monthStart = targetRecord.Target_Month__c.toStartOfMonth();
                Date monthEnd = monthStart.addMonths(1).addDays(-1);

                if (minDate == null || monthStart < minDate) {
                    minDate = monthStart;
                }

                if (maxDate == null || monthEnd > maxDate) {
                    maxDate = monthEnd;
                }
            }
        }

        // Map employee and month to Closed Won revenue
        Map<String, Decimal> revenueMap = new Map<String, Decimal>();

        if (!employeeIds.isEmpty() && minDate != null && maxDate != null) {

            for (AggregateResult ar : [
                SELECT OwnerId ownerId,
                       CALENDAR_MONTH(CloseDate) monthValue,
                       CALENDAR_YEAR(CloseDate) yearValue,
                       SUM(Amount) totalRevenue
                FROM Opportunity
                WHERE OwnerId IN :employeeIds
                  AND IsWon = true
                  AND CloseDate >= :minDate
                  AND CloseDate <= :maxDate
                GROUP BY OwnerId, CALENDAR_MONTH(CloseDate),
                         CALENDAR_YEAR(CloseDate)
            ]) {

                String key = String.valueOf(ar.get('ownerId')) + '-' +
                    String.valueOf(ar.get('yearValue')) + '-' +
                    String.valueOf(ar.get('monthValue'));

                revenueMap.put(key, (Decimal) ar.get('totalRevenue'));
            }
        }

        // Calculate performance for approved targets only
        for (TargetPerformanceRow row : results) {

            if (row.targetStatus != 'Approved' ||
                row.targetEmployeeId == null ||
                row.targetMonth == null) {
                continue;
            }

            String key = String.valueOf(row.targetEmployeeId) + '-' +
                String.valueOf(row.targetMonth.year()) + '-' +
                String.valueOf(row.targetMonth.month());

            Decimal revenue = revenueMap.containsKey(key)
                ? revenueMap.get(key)
                : 0;

            row.achievement = revenue;

            // Calculate achievement percentage
            if (row.targetAmount != null && row.targetAmount > 0) {
                row.achievementPercentage =
                    (revenue / row.targetAmount) * 100;
            }

            // Calculate remaining gap
            row.targetGap = row.targetAmount == null
                ? 0
                : row.targetAmount - revenue;

            if (row.targetGap < 0) {
                row.targetGap = 0;
            }
        }

        return results;
    }
}
/*
 * This controller fetches Sales Target records and calculates monthly Closed Won revenue for each employee.
 * It uses Aggregate SOQL to group revenue by employee and month, a Map to match revenue with targets,
 * and a Wrapper class to send target, achievement, achievement percentage and remaining gap to the LWC.
 * Only Approved targets are considered for official achievement calculations.
 */