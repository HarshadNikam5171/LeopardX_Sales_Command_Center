import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import deleteVisit from '@salesforce/apex/SalesVisitListController.deleteVisit';
import LightningConfirm from 'lightning/confirm';

// Import the Apex method that fetches Sales Visit records
import getRecentVisits from '@salesforce/apex/SalesVisitListController.getRecentVisits';

export default class LeopardXSalesVisitList extends LightningElement {

    // Columns displayed in the datatable
    columns = [
        {
            label: 'Visit Number',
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
            label: 'Sales Officer',
            fieldName: 'officerName',
            type: 'text'
        },
        {
            label: 'Visit Date',
            fieldName: 'Visit_Date__c',
            type: 'date'
        },
        {
            label: 'Purpose',
            fieldName: 'Visit_Purpose__c',
            type: 'text'
        },
        {
            label: 'Outcome',
            fieldName: 'Visit_Outcome__c',
            type: 'text'
        },
        {
            label: 'Remarks',
            fieldName: 'Remarks__c',
            type: 'text',
            wrapText: true
        },
        {
            type: 'button-icon',
            fixedWidth: 50,
            typeAttributes: {
                iconName: 'utility:delete',
                title: 'Delete Visit',
                alternativeText: 'Delete Visit',
                variant: 'bare',
                name: 'delete'
            }
        }

    ];

    // Stores records received from Apex
    visits = [];

        // Stores the text entered in the search box
    searchTerm = '';

    // Loading indicator
    isLoading = true;

    // Controls visibility of the New Visit form
    showNewVisitForm = false;

    // Tracks the record submission process
    isSaving = false;

    // Stores error message
    errorMessage;

    // Stores the original Apex wire response for refreshing
    wiredVisitResult;


    // Call Apex and receive Sales Visit records
        @wire(getRecentVisits)
        wiredVisits(result) {

            // Save the wire response so we can refresh it later
            this.wiredVisitResult = result;

            const { data, error } = result;

            if (data) {

                // Prepare records for the datatable
                this.visits = data.map(record => ({
                    ...record,

                    // Extract related Account name
                    accountName: record.Account__r
                        ? record.Account__r.Name
                        : 'No Account',

                    // Extract related Sales Officer name
                    officerName: record.Sales_Officer__r
                        ? record.Sales_Officer__r.Name
                        : 'Unassigned',

                    // Create record navigation URL
                    recordUrl: '/' + record.Id
                }));

                this.errorMessage = undefined;
                this.isLoading = false;

            } else if (error) {

                // Store the error message
                this.visits = [];
                this.errorMessage =
                    error.body?.message || 'Unable to load Sales Visits.';

                this.isLoading = false;
            }
        }

    // Update search text whenever the user types
        handleSearch(event) {
            this.searchTerm = event.target.value;
        }

        // Open the New Visit form
        handleNewVisit() {
            this.showNewVisitForm = true;
        }

        // Close the New Visit form
        handleCloseForm() {
            this.showNewVisitForm = false;
        }

        // Start saving state when the form is submitted
        handleSubmit() {
            this.isSaving = true;
        }

        // Return only visits matching the search text
        get filteredVisits() {

            // If search is empty, display all visits
            if (!this.searchTerm) {
                return this.visits;
            }

            // Convert search text to lowercase for case-insensitive matching
            const searchKey = this.searchTerm.toLowerCase();

            // Filter visits using relevant fields
            return this.visits.filter(visit => {

                return [
                    visit.Name,
                    visit.accountName,
                    visit.officerName,
                    visit.Visit_Purpose__c,
                    visit.Visit_Outcome__c,
                    visit.Remarks__c
                ]
                .filter(value => value) // Ignore empty values
                .some(value =>
                    String(value).toLowerCase().includes(searchKey)
                );
            });
        }

        // Check whether search returned no matching records
        get hasNoSearchResults() {
            return this.visits.length > 0 &&
                this.filteredVisits.length === 0;
        }

        // Check whether Salesforce returned any visit records
        get hasNoVisits() {
            return this.visits.length === 0;
        }

        // Refresh Sales Visit records
        async handleRefresh() {

            // Show loading state while records refresh
            this.isLoading = true;

            try {

                // Refresh the cached Apex response
                await refreshApex(this.wiredVisitResult);

            } catch (error) {

                // Show error if refresh fails
                this.errorMessage =
                    error.body?.message || 'Unable to refresh Sales Visits.';

            } finally {

                // Stop loading indicator
                this.isLoading = false;
            }
        }
             
            
        // Handle successful Sales Visit creation
        async handleSaveSuccess() {

            // Reset all form fields
            this.template.querySelectorAll('lightning-input-field')
                .forEach(field => field.reset());

            // Close the form
            this.showNewVisitForm = false;

            // Show success notification
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Sales Visit created successfully.',
                    variant: 'success'
                })
            );

            // Refresh the visit records
            await refreshApex(this.wiredVisitResult);

            // End saving state
            this.isSaving = false;
        }

        // Handle actions clicked inside the datatable
        async handleRowAction(event) {

            // Get action name and selected row record
            const actionName = event.detail.action.name;
            const row = event.detail.row;

            // Handle delete action
            if (actionName === 'delete') {

                // Ask user for confirmation
                const confirmed = await LightningConfirm.open({
                    label: 'Delete Sales Visit',
                    message: `Are you sure you want to delete ${row.Name}? This action cannot be undone.`,
                    theme: 'warning'
                });

                // Stop if the user cancels
                if (!confirmed) {
                    return;
                }

                try {

                    // Delete record through Apex
                    await deleteVisit({
                        visitId: row.Id
                    });

                    // Show success notification
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Success',
                            message: 'Sales Visit deleted successfully.',
                            variant: 'success'
                        })
                    );

                    // Refresh the datatable
                    await refreshApex(this.wiredVisitResult);

                } catch (error) {

                    // Display deletion error
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Delete Failed',
                            message: error.body?.message || 'Unable to delete Sales Visit.',
                            variant: 'error'
                        })
                    );
                }
            }
        }
}
// Why map() is important
// Salesforce returns records containing relationship objects.
// We transform them into simple display properties like accountName and officerName 
// so the datatable can easily display them.