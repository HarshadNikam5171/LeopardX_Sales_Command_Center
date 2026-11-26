
@IsTest
private class OpportunityListControllerTest {

    @IsTest
    static void testGetRecentOpportunities() {

        // 1. Create test Account
        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;

        // 2. Create test Opportunities
        List<Opportunity> opportunities = new List<Opportunity>();

        opportunities.add(new Opportunity(
            Name = 'Won Deal 1',
            AccountId = acc.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 100000
        ));

        opportunities.add(new Opportunity(
            Name = 'Won Deal 2',
            AccountId = acc.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 500000
        ));

        insert opportunities;

        // 3. Call Apex controller
        Test.startTest();

        List<Opportunity> results =
            OpportunityListController.getRecentOpportunities();

        Test.stopTest();

        // 4. Verify record count
        System.assertEquals(
            2,
            results.size(),
            'Expected exactly 2 Opportunities.'
        );

        // 5. Find Won Deal 1
        Opportunity wonDeal;

        for (Opportunity record : results) {
            if (record.Name == 'Won Deal 1') {
                wonDeal = record;
                break;
            }
        }

        System.assertNotEquals(
            null,
            wonDeal,
            'Won Deal 1 should be returned.'
        );

        // 6. Verify Opportunity details
        System.assertEquals(
            'Test Account',
            wonDeal.Account.Name,
            'Account relationship should be returned.'
        );

        System.assertEquals(
            100000,
            wonDeal.Amount,
            'Opportunity amount should match.'
        );

        System.assertEquals(
            'Closed Won',
            wonDeal.StageName,
            'Opportunity stage should be Closed Won.'
        );
    }
}
