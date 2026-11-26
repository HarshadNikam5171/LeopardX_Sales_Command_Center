public with sharing class OpportunityListController {           //with sharing	Respects record-level sharing

    @AuraEnabled(cacheable=true)                                //@AuraEnabled	Makes method accessible to LWC //cacheable=true	Allows read-only wire access and caching
    public static List<Opportunity> getRecentOpportunities() {

        List<Opportunity> opportunities = [                     //Returns multiple Opportunity records
            SELECT
                Id,
                Name,
                Account.Name,
                StageName,
                Amount,
                CloseDate,
                Opportunity_Size__c,
                Commission_Rate__c,
                Commission_Amount__c
            FROM Opportunity
            WITH USER_MODE                                  //Enforces object and field permissions
            ORDER BY LastModifiedDate DESC                  //	Shows recently modified records first
            LIMIT 100                                       //Restricts the initial result set
        ];

        return opportunities;
    }
}