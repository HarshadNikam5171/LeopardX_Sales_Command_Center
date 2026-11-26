@IsTest
private class TeamPerformanceControllerTest {

    @IsTest
    static void testTeamPerformance() {

        // Create a test Account.
        Account testAccount = new Account(
            Name = 'Team Performance Test'
        );
        insert testAccount;

        // Create a Closed Won Opportunity owned by the current test user.
        Opportunity wonOpportunity = new Opportunity(
            Name = 'Performance Won Deal',
            AccountId = testAccount.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 100000
        );

        // Create an open Pipeline Opportunity.
        Opportunity openOpportunity = new Opportunity(
            Name = 'Performance Pipeline Deal',
            AccountId = testAccount.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            Amount = 50000
        );

        insert new List<Opportunity>{
            wonOpportunity,
            openOpportunity
        };

        // Create an approved target for the current user.
        Date monthStart = Date.today().toStartOfMonth();

        Sales_Target__c testTarget = new Sales_Target__c(
            Target_Employee__c = UserInfo.getUserId(),
            Target_Month__c = monthStart,
            Target_Amount__c = 200000,
            Target_Status__c = 'Approved',
            Employee_Month_Key__c =
                UserInfo.getUserId() + '-' +
                String.valueOf(monthStart.year()) + '-' +
                String.valueOf(monthStart.month())
        );

        insert testTarget;

        // Execute the hierarchy-aware performance controller.
        Test.startTest();

        List<TeamPerformanceController.PerformanceRow> results =
            TeamPerformanceController.getTeamPerformance();

        Test.stopTest();

        // Ensure the controller returned employee data.
        System.assert(
            !results.isEmpty(),
            'Performance results should not be empty.'
        );

        // Locate the current user in the results.
        TeamPerformanceController.PerformanceRow currentUserRow;

        for (TeamPerformanceController.PerformanceRow row : results) {
            if (row.employeeId == UserInfo.getUserId()) {
                currentUserRow = row;
                break;
            }
        }

        // Ensure the current user is included in the team.
        System.assertNotEquals(
            null,
            currentUserRow,
            'Current user should be included in the team.'
        );

        // Verify Closed Won revenue.
        System.assertEquals(
            100000,
            currentUserRow.wonRevenue,
            'Won revenue should equal 100000.'
        );

        // Verify Closed Won deal count.
        System.assertEquals(
            1,
            currentUserRow.wonDeals,
            'Won deal count should equal 1.'
        );

        // Verify open Pipeline.
        System.assertEquals(
            50000,
            currentUserRow.pipelineAmount,
            'Pipeline amount should equal 50000.'
        );

        // Verify approved target.
        System.assertEquals(
            200000,
            currentUserRow.approvedTarget,
            'Approved target should equal 200000.'
        );

        // Verify target achievement.
        System.assertEquals(
            50,
            currentUserRow.achievementPercent,
            'Achievement should equal 50 percent.'
        );
    }


    @IsTest
    static void testManagerCanSeeSubordinatePerformance() {

        // STEP 1: Create a parent role for our test manager.
        UserRole managerRole = new UserRole(
            Name = 'Test Performance Manager Role'
        );
        insert managerRole;

        // STEP 2: Create a child role under the manager's role.
        // This simulates a real Salesforce reporting hierarchy.
        UserRole subordinateRole = new UserRole(
            Name = 'Test Performance Subordinate Role',
            ParentRoleId = managerRole.Id
        );
        insert subordinateRole;

        // STEP 3: Get the Profile ID of the current test user.
        // We use the same Profile to create test users.
        Profile profileRecord = [
            SELECT Id
            FROM Profile
            WHERE Id = :UserInfo.getProfileId()
            LIMIT 1
        ];

        // STEP 4: Create the manager test user.
        User manager = new User(
            FirstName = 'Test',
            LastName = 'Manager',
            Alias = 'tmanager',
            Email = 'manager@testleopardx.com',
            Username = 'manager' + System.currentTimeMillis() + '@testleopardx.com',
            ProfileId = profileRecord.Id,
            UserRoleId = managerRole.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );

        // STEP 5: Create the subordinate test user.
        User subordinate = new User(
            FirstName = 'Test',
            LastName = 'Subordinate',
            Alias = 'tsub',
            Email = 'subordinate@testleopardx.com',
            Username = 'subordinate' + System.currentTimeMillis() + '@testleopardx.com',
            ProfileId = profileRecord.Id,
            UserRoleId = subordinateRole.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );

        // Insert both test users.
        insert new List<User>{ manager, subordinate };

        // STEP 6: Run the business-data creation as the manager.
        // runAs helps separate setup-object DML from business-object DML.
        System.runAs(manager) {

            // Create an Account for the subordinate's deal.
            Account testAccount = new Account(
                Name = 'Hierarchy Performance Account'
            );
            insert testAccount;

            // Create a Closed Won Opportunity owned by the subordinate.
            Opportunity subordinateDeal = new Opportunity(
                Name = 'Subordinate Won Deal',
                AccountId = testAccount.Id,
                OwnerId = subordinate.Id,
                StageName = 'Closed Won',
                CloseDate = Date.today(),
                Amount = 75000
            );
            insert subordinateDeal;

            // STEP 7: Execute the controller as the manager.
            Test.startTest();

            List<TeamPerformanceController.PerformanceRow> results =
                TeamPerformanceController.getTeamPerformance();

            Test.stopTest();

            // STEP 8: Verify that the subordinate appears in the results.
            TeamPerformanceController.PerformanceRow subordinateRow;

            for (TeamPerformanceController.PerformanceRow row : results) {
                if (row.employeeId == subordinate.Id) {
                    subordinateRow = row;
                    break;
                }
            }

            // The manager's team must include the subordinate.
            System.assertNotEquals(
                null,
                subordinateRow,
                'Manager should see the subordinate in team performance.'
            );

            // STEP 9: Verify the subordinate's Closed Won revenue.
            System.assertEquals(
                75000,
                subordinateRow.wonRevenue,
                'Subordinate Won revenue should equal 75000.'
            );

            // Verify the subordinate's Won deal count.
            System.assertEquals(
                1,
                subordinateRow.wonDeals,
                'Subordinate should have one Won deal.'
            );


            // Verify the subordinate has no approved target.
            System.assertEquals(
                0,
                subordinateRow.approvedTarget,
                'Subordinate target should be zero when no approved target exists.'
            );

            // Achievement must remain zero when the target is zero.
            // This prevents division-by-zero calculations.
            System.assertEquals(
                0,
                subordinateRow.achievementPercent,
                'Achievement should be zero when no approved target exists.'
            );


            // STEP 10: Verify the manager is also included in the results.
            // The manager has no Opportunities or approved target.
            TeamPerformanceController.PerformanceRow managerRow;

            for (TeamPerformanceController.PerformanceRow row : results) {
                if (row.employeeId == manager.Id) {
                    managerRow = row;
                    break;
                }
            }

            // A team member with zero activity should still be included.
            System.assertNotEquals(
                null,
                managerRow,
                'Manager should appear even when they have no sales activity.'
            );

            // Verify the manager has zero Won revenue.
            System.assertEquals(
                0,
                managerRow.wonRevenue,
                'Manager Won revenue should be zero.'
            );

            // Verify the manager has zero Won deals.
            System.assertEquals(
                0,
                managerRow.wonDeals,
                'Manager Won deal count should be zero.'
            );

            // Verify the manager has zero open pipeline.
            System.assertEquals(
                0,
                managerRow.pipelineAmount,
                'Manager pipeline should be zero.'
            );

            // Verify the manager has no approved target.
            System.assertEquals(
                0,
                managerRow.approvedTarget,
                'Manager approved target should be zero.'
            );

            // Verify achievement remains zero.
            System.assertEquals(
                0,
                managerRow.achievementPercent,
                'Manager achievement should be zero.'
            );


        }
        
    }


    @IsTest
    static void testInactiveSubordinateIsExcluded() {

        // STEP 1: Create the manager's role.
        UserRole managerRole = new UserRole(
            Name = 'Inactive Test Manager Role'
        );
        insert managerRole;

        // STEP 2: Create a child role for the inactive employee.
        UserRole subordinateRole = new UserRole(
            Name = 'Inactive Test Subordinate Role',
            ParentRoleId = managerRole.Id
        );
        insert subordinateRole;

        // STEP 3: Get the current user's Profile.
        Profile profileRecord = [
            SELECT Id
            FROM Profile
            WHERE Id = :UserInfo.getProfileId()
            LIMIT 1
        ];

        // STEP 4: Create a manager test user.
        User manager = new User(
            FirstName = 'Test',
            LastName = 'InactiveManager',
            Alias = 'inmgr',
            Email = 'inactivemanager@testleopardx.com',
            Username = 'inactivemanager' + System.currentTimeMillis() + '@testleopardx.com',
            ProfileId = profileRecord.Id,
            UserRoleId = managerRole.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );

        // STEP 5: Create an inactive subordinate user.
        // This user belongs to a child role but is deactivated.
        User inactiveSubordinate = new User(
            FirstName = 'Test',
            LastName = 'InactiveSubordinate',
            Alias = 'inactsub',
            Email = 'inactivesub@testleopardx.com',
            Username = 'inactivesubordinate' + System.currentTimeMillis() + '@testleopardx.com',
            ProfileId = profileRecord.Id,
            UserRoleId = subordinateRole.Id,
            IsActive = false,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );

        // Insert both users.
        insert new List<User>{ manager, inactiveSubordinate };

        // STEP 6: Execute the controller as the manager.
        System.runAs(manager) {

            Test.startTest();

            List<TeamPerformanceController.PerformanceRow> results =
                TeamPerformanceController.getTeamPerformance();

            Test.stopTest();

            // STEP 7: Check whether the inactive user appears.
            Boolean inactiveUserFound = false;

            for (TeamPerformanceController.PerformanceRow row : results) {
                if (row.employeeId == inactiveSubordinate.Id) {
                    inactiveUserFound = true;
                    break;
                }
            }

            // STEP 8: The inactive employee must not be included.
            System.assertEquals(
                false,
                inactiveUserFound,
                'Inactive employees must not appear in team performance.'
            );
        }
    }


    @IsTest
    static void testUserWithoutRoleSeesOnlyOwnPerformance() {

        // STEP 1: Retrieve the current user's Profile.
        Profile profileRecord = [
            SELECT Id
            FROM Profile
            WHERE Id = :UserInfo.getProfileId()
            LIMIT 1
        ];

        // STEP 2: Create a test user without a Salesforce role.
        User noRoleUser = new User(
            FirstName = 'Test',
            LastName = 'NoRoleUser',
            Alias = 'norole',
            Email = 'norole@testleopardx.com',
            Username = 'norole' + System.currentTimeMillis() + '@testleopardx.com',
            ProfileId = profileRecord.Id,
            UserRoleId = null,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );

        // Insert the user with no role.
        insert noRoleUser;

        // STEP 3: Run the controller as this user.
        System.runAs(noRoleUser) {

            // Create an Account for this user's Opportunity.
            Account testAccount = new Account(
                Name = 'No Role Performance Account'
            );
            insert testAccount;

            // Create a Closed Won Opportunity owned by this user.
            Opportunity ownDeal = new Opportunity(
                Name = 'No Role Won Deal',
                AccountId = testAccount.Id,
                StageName = 'Closed Won',
                CloseDate = Date.today(),
                Amount = 25000,
                OwnerId = noRoleUser.Id
            );
            insert ownDeal;

            // STEP 4: Execute the performance controller.
            Test.startTest();

            List<TeamPerformanceController.PerformanceRow> results =
                TeamPerformanceController.getTeamPerformance();

            Test.stopTest();

            // STEP 5: Verify exactly one employee is returned.
            System.assertEquals(
                1,
                results.size(),
                'A user without a role should see only their own performance.'
            );

            // Verify the returned employee is the logged-in user.
            System.assertEquals(
                noRoleUser.Id,
                results[0].employeeId,
                'The returned performance row must belong to the current user.'
            );

            // STEP 6: Verify the user's own revenue.
            System.assertEquals(
                25000,
                results[0].wonRevenue,
                'Own Won revenue should equal 25000.'
            );
        }
    }
    



}   