
@IsTest
private class SalesOverviewControllerTest {

    @IsTest
    static void testDashboardSummary() {

        // Arrange: Create test Account
        Account acc = new Account(
            Name = 'Dashboard Test Account'
        );
        insert acc;

        // Arrange: Create test Opportunities
        List<Opportunity> opportunities = new List<Opportunity>();

        opportunities.add(new Opportunity(
            Name = 'Won Deal 1',
            AccountId = acc.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 40000
        ));

        opportunities.add(new Opportunity(
            Name = 'Won Deal 2',
            AccountId = acc.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 100000
        ));

        opportunities.add(new Opportunity(
            Name = 'Open Deal',
            AccountId = acc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            Amount = 100000
        ));

        insert opportunities;

        // Arrange: Create an approved Sales Target
        Date currentMonth = Date.newInstance(
            Date.today().year(),
            Date.today().month(),
            1
        );

        Sales_Target__c target = new Sales_Target__c(
            Target_Employee__c = UserInfo.getUserId(),
            Target_Month__c = currentMonth,
            Target_Amount__c = 75000,
            Target_Status__c = 'Approved',
            Employee_Month_Key__c = 'TEST-' + Date.today().format()
        );

        insert target;

        // Act: Execute the dashboard controller method
        Test.startTest();

        SalesOverviewSummary result =
            SalesOverviewController.getDashboardSummary();

        Test.stopTest();

        // Assert: Verify dashboard KPI values
        System.assertEquals(
            140000,
            result.totalWonRevenue,
            'Total Closed Won revenue should be 140000'
        );

        System.assertEquals(
            2,
            result.wonOpportunityCount,
            'There should be 2 Closed Won opportunities'
        );

        System.assertEquals(
            100000,
            result.openPipelineAmount,
            'Open pipeline amount should be 100000'
        );

        System.assertEquals(
            75000,
            result.approvedSalesTarget,
            'Approved sales target should be 75000'
        );

        System.assertEquals(
            1,
            result.approvedTargetCount,
            'There should be 1 approved sales target'
        );
    }
}
