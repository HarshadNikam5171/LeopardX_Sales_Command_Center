public with sharing class SalesVisitListController {        //with sharing — respects record-level sharing access.

    // Fetch the latest Sales Visit records for our LWC
    @AuraEnabled(cacheable=true)                            //Exposes method to Lightning components.//Allows caching for read-only data retrieval.
    public static List<Sales_Visit__c> getRecentVisits() {  //public:Method can be accessed from LWC.//static:Method is called on the class, not an instance//LIST Returns multiple Sales Visit records.

        // Query visit details and related Account/Officer names
        return [
            SELECT Id, Name, Account__c, Account__r.Name,//>>gets the related Account's Name through the lookup relationship.//Account__c	Stores the related Account record ID.
                   Sales_Officer__c, Sales_Officer__r.Name,//gets the related user's Name.//Sales_Officer__c:Stores the linked User ID.
                   Visit_Date__c, Visit_Purpose__c,
                   Visit_Outcome__c, Remarks__c
            FROM Sales_Visit__c
            ORDER BY Visit_Date__c DESC NULLS LAST    //ORDER BY Visit_Date__c DESC — latest visits first.//NULLS LAST — records without dates go at the bottom.
            LIMIT 100
        ];
    }

        // Delete a Sales Visit after confirmation from the UI
    @AuraEnabled
    public static void deleteVisit(Id visitId) {

        // Prevent deletion when no record ID is supplied
        if (visitId == null) {
            throw new AuraHandledException('Visit ID is required.');
        }

        // Retrieve the visit record before deletion
        List<Sales_Visit__c> visits = [
            SELECT Id
            FROM Sales_Visit__c
            WHERE Id = :visitId
            LIMIT 1
        ];

        // Ensure the record exists
        if (visits.isEmpty()) {
            throw new AuraHandledException('Sales Visit not found.');
        }

        // Delete the selected record
        delete visits[0];
    }
}
