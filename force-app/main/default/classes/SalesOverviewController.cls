
public with sharing class SalesOverviewController {

    @AuraEnabled(cacheable=true)
    public static SalesOverviewSummary getDashboardSummary() {

        SalesOverviewSummary summary = new SalesOverviewSummary();

        // Query 1: Closed Won revenue and opportunity count
        AggregateResult wonResult = [
            SELECT SUM(Amount) totalRevenue, COUNT(Id) wonCount
            FROM Opportunity
            WHERE StageName = 'Closed Won'
            WITH USER_MODE
        ];

        // Query 2: Open pipeline amount
        AggregateResult pipelineResult = [
            SELECT SUM(Amount) pipelineAmount
            FROM Opportunity
            WHERE IsClosed = false
            WITH USER_MODE
        ];

        // Query 3: Current month's approved sales targets
        AggregateResult targetResult = [
            SELECT SUM(Target_Amount__c) totalTarget, //calculates the total approved target amount.
                COUNT(Id) targetCount   //counts approved target records.
            FROM Sales_Target__c
            WHERE Target_Month__c = THIS_MONTH  //filters records for the current calendar month.
            AND Target_Status__c = 'Approved'   //excludes Draft and Rejected records.
            WITH USER_MODE      //enforces the running user's object and field permissions.
        ];

        // Assign query results to our DTO
        summary.totalWonRevenue =
            (Decimal) wonResult.get('totalRevenue');

        summary.wonOpportunityCount =
            (Integer) wonResult.get('wonCount');

        summary.openPipelineAmount =
            (Decimal) pipelineResult.get('pipelineAmount');

        // Assign approved sales target results to DTO
        summary.approvedSalesTarget =
            (Decimal) targetResult.get('totalTarget');

        summary.approvedTargetCount =
            (Integer) targetResult.get('targetCount');

        // Handle empty aggregate results
        if (summary.totalWonRevenue == null) {
            summary.totalWonRevenue = 0;
        }

        if (summary.openPipelineAmount == null) {
            summary.openPipelineAmount = 0;
        }

        if (summary.approvedSalesTarget == null) {
            summary.approvedSalesTarget = 0;
        }

        return summary;
    }
}

/*
 * PURPOSE:
 * This is the UI-facing Apex Controller for the LeopardX Sales Command
 * Center. It connects our LWC dashboard with Salesforce data and provides
 * business KPI information to display on the Sales Overview screen.
 *
 * HOW IT WORKS:
 * When the LWC dashboard requests data, the @AuraEnabled method
 * getDashboardSummary() executes automatically through the LWC wire
 * service. It runs aggregate SOQL queries on Opportunity records to
 * calculate Closed Won revenue, the number of Won Opportunities, and
 * the total value of the Open Sales Pipeline.
 *
 * MAIN CONCEPTS:
 * 1. with sharing - Respects the current user's record-level sharing.
 * 2. @AuraEnabled(cacheable=true) - Exposes the read-only Apex method
 *    to LWC and allows its result to be cached.
 * 3. AggregateResult - Stores results returned by aggregate SOQL queries.
 * 4. SUM(Amount) - Calculates the total Opportunity revenue.
 * 5. COUNT(Id) - Counts the matching Opportunity records.
 * 6. WITH USER_MODE - Enforces object, field and record access for queries.
 * 7. Null Handling - Converts empty aggregate values into zero.
 *
 * EXECUTION FLOW:
 * LWC Request -> getDashboardSummary() -> Aggregate SOQL Queries
 * -> Assign KPI Values to DTO -> Return Summary to LWC.
 *
 * IMPORTANT:
 * This class only retrieves and calculates dashboard information.
 * It does not create, update or delete Salesforce records.
 * Existing Phase 7 Trigger Handlers remain responsible for business
 * automation when records are changed.
 */
