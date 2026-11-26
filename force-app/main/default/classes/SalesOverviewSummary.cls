
public class SalesOverviewSummary {

    @AuraEnabled
    public Decimal totalWonRevenue { get; set; }

    @AuraEnabled
    public Integer wonOpportunityCount { get; set; }

    @AuraEnabled
    public Decimal openPipelineAmount { get; set; }

    @AuraEnabled
    public Decimal approvedSalesTarget { get; set; }

    @AuraEnabled
    public Integer approvedTargetCount { get; set; }
}


/*
 * PURPOSE:
 * This class is a Data Transfer Object (DTO) for the LeopardX Sales
 * Command Center. Its responsibility is to carry calculated KPI values
 * from the Apex Controller to the Lightning Web Component.
 *
 * HOW IT WORKS:
 * SalesOverviewController creates an instance of this class, assigns
 * the results of its aggregate SOQL queries to the properties, and
 * returns the object to the LWC dashboard.
 *
 * MAIN PROPERTIES:
 * 1. totalWonRevenue - Stores the total Amount of Closed Won Opportunities.
 * 2. wonOpportunityCount - Stores the number of Closed Won Opportunities.
 * 3. openPipelineAmount - Stores the total Amount of open Opportunities.
 *
 * IMPORTANT CONCEPTS:
 * 1. DTO (Data Transfer Object) - Transfers structured data between
 *    the Apex backend and LWC frontend.
 * 2. @AuraEnabled - Makes these properties accessible to LWC through
 *    an Aura-enabled Apex response.
 * 3. Getter and Setter - Allow the controller to assign values and
 *    the LWC framework to access the returned properties.
 *
 * EXECUTION FLOW:
 * Controller Creates DTO -> Assigns KPI Values -> Returns DTO
 * -> LWC Receives Data -> Dashboard Displays KPI Values.
 *
 * IMPORTANT:
 * This class contains only data properties. It does not execute SOQL
 * queries, calculate business metrics, or perform DML operations.
 * The calculation responsibility belongs to SalesOverviewController.
 */
