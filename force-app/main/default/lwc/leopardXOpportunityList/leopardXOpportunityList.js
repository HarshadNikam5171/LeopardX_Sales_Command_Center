
import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';

// Import Apex method to fetch Opportunity records
import getRecentOpportunities
    from '@salesforce/apex/OpportunityListController.getRecentOpportunities';

export default class LeopardXOpportunityList extends LightningElement {

    // Defines the columns displayed in the Lightning datatable
    columns = [
        {
            label: 'Opportunity',
            fieldName: 'recordUrl',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'Name' },
                target: '_self'
            }
        },
        {
            label: 'Account',
            fieldName: 'accountName',
            type: 'text'
        },
        {
            label: 'Stage',
            fieldName: 'StageName',
            type: 'text'
        },
        {
            label: 'Amount',
            fieldName: 'Amount',
            type: 'currency',
            typeAttributes: {
                currencyCode: 'INR',
                maximumFractionDigits: 0
            }
        },
        {
            label: 'Close Date',
            fieldName: 'CloseDate',
            type: 'date'
        },
        {
            label: 'Size',
            fieldName: 'Opportunity_Size__c',
            type: 'text'
        },
        {
            label: 'Commission',
            fieldName: 'Commission_Amount__c',
            type: 'currency',
            typeAttributes: {
                currencyCode: 'INR',
                maximumFractionDigits: 0
            }
        }
    ];

    // Options displayed in the Stage dropdown
stageOptions = [
    { label: 'All Stages', value: 'ALL' },
    { label: 'Prospecting', value: 'Prospecting' },
    { label: 'Qualification', value: 'Qualification' },
    { label: 'Needs Analysis', value: 'Needs Analysis' },
    { label: 'Value Proposition', value: 'Value Proposition' },
    { label: 'Negotiation', value: 'Negotiation' },
    { label: 'Closed Won', value: 'Closed Won' },
    { label: 'Closed Lost', value: 'Closed Lost' }
];

// Stores the currently selected stage
selectedStage = 'ALL';

    // Stores all Opportunity records received from Apex
    opportunities = [];

    // Stores only the records currently displayed in the table
    filteredOpportunities = [];

    // Stores the text entered by the user in the search box
    searchTerm = '';

    // Controls the loading spinner
    isLoading = true;

    // Stores the wire result needed by refreshApex()
    wiredResult;

    // Controls the refresh button loading state
    isRefreshing = false;

    // Stores error information if Apex fails
    errorMessage;

    // Wire connects the Apex method to this LWC
    @wire(getRecentOpportunities)
    wiredOpportunities(result) {

    // Store the complete wire result for future refresh
    this.wiredResult = result;

    // Extract the data and error from the wire result
    const { data, error } = result;

        // Executes when Apex successfully returns records
        if (data) {

            // Prepare records for the UI by adding Account name and record URL
            this.opportunities = data.map(record => ({
                ...record,
                accountName: record.Account
                    ? record.Account.Name
                    : 'No Account',
                recordUrl: '/' + record.Id
            }));

            // Apply the current search to the received records
            this.applySearch();

            // Clear previous error and stop loading
            this.errorMessage = undefined;
            this.isLoading = false;
        }

        // Executes when Apex returns an error
        else if (error) {

            this.errorMessage =
                error.body?.message || 'Unable to load opportunities.';

            this.isLoading = false;
        }
    }

    // Executes whenever the user changes the search input
    handleSearchChange(event) {

        // Store the search text entered by the user
        this.searchTerm = event.target.value;

        // Update the table with matching records
        this.applySearch();
    }
    // Executes when the user selects a stage
    handleStageChange(event) {

            // Store the selected stage
            this.selectedStage = event.detail.value;

            // Refresh the filtered table
            this.applySearch();
    }

        // Refreshes the Opportunity records from Salesforce
    async handleRefresh() {

        // Show loading state on the refresh button
        this.isRefreshing = true;

        try {

            // Refresh the Apex wire data
            await refreshApex(this.wiredResult);

        } catch (error) {

            // Display refresh error if refresh fails
            this.errorMessage =
                error.body?.message || 'Unable to refresh opportunities.';

        } finally {

            // Stop the refresh loading state
            this.isRefreshing = false;
        }
    }

    // Filters records based on Opportunity name, Account or Stage
    // Filters records using search text and selected stage
    applySearch() {

        // Normalize search text
        const searchKey = this.searchTerm.trim().toLowerCase();

        // Filter original records using both conditions
        this.filteredOpportunities = this.opportunities.filter(record => {

            // Prepare searchable fields
            const opportunityName = (record.Name || '').toLowerCase();
            const accountName = (record.accountName || '').toLowerCase();
            const stageName = (record.StageName || '').toLowerCase();

            // Check whether text matches any searchable field
            const matchesSearch =
                opportunityName.includes(searchKey) ||
                accountName.includes(searchKey) ||
                stageName.includes(searchKey);

            // Check whether selected stage matches the record
            const matchesStage =
                this.selectedStage === 'ALL' ||
                record.StageName === this.selectedStage;

            // Record must satisfy both conditions
            return matchesSearch && matchesStage;
        });
    }
}
