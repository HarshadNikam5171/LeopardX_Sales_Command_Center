
import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';

// Fetch targets with achievement calculations
import getTargetPerformance
    from '@salesforce/apex/SalesTargetListController.getTargetPerformance';

export default class LeopardXSalesTargetList extends LightningElement {

    // Table columns
   
        columns = [
            {
                label: 'Target Name',
                fieldName: 'recordUrl',
                type: 'url',
                typeAttributes: {
                    label: { fieldName: 'recordName' },
                    target: '_self'
                }
            },
            {
                label: 'Employee',
                fieldName: 'employeeName',
                type: 'text'
            },
            {
                label: 'Target Month',
                fieldName: 'targetMonth',
                type: 'date-local'
            },
            {
                label: 'Target',
                fieldName: 'targetAmount',
                type: 'currency',
                typeAttributes: {
                    currencyCode: 'INR',
                    maximumFractionDigits: 0
                }
            },
            {
                label: 'Achievement',
                fieldName: 'achievement',
                type: 'currency',
                typeAttributes: {
                    currencyCode: 'INR',
                    maximumFractionDigits: 0
                }
            },
            {
                label: 'Achievement %',
                fieldName: 'achievementPercentageDisplay',
                type: 'text'
            },
            {
                label: 'Gap',
                fieldName: 'targetGap',
                type: 'currency',
                typeAttributes: {
                    currencyCode: 'INR',
                    maximumFractionDigits: 0
                }
            },
            {
                label: 'Status',
                fieldName: 'targetStatus',
                type: 'text'
            },
            {
                label: 'Notes',
                fieldName: 'notes',
                type: 'text',
                wrapText: true
            }
        ];


    // Original records from Apex
    targets = [];

    // Records displayed after filtering
    filteredTargets = [];

    // Search and status selection
    searchTerm = '';
    selectedStatus = 'ALL';

    // Loading states
    isLoading = true;
    isRefreshing = false;

    // Error handling
    errorMessage;

    // Store wire response for refresh
    wiredTargetResult;

    // Status filter choices
    statusOptions = [
        { label: 'All Statuses', value: 'ALL' },
        { label: 'Draft', value: 'Draft' },
        { label: 'Submitted', value: 'Submitted' },
        { label: 'Approved', value: 'Approved' },
        { label: 'Rejected', value: 'Rejected' }
    ];

    // Fetch calculated target performance from Apex
    @wire(getTargetPerformance)
    wiredTargets(result) {

        this.wiredTargetResult = result;

        const { data, error } = result;

        if (data) {

            // Prepare records for datatable
            this.targets = data.map(record => ({
                ...record,

                // Format percentage for display
                achievementPercentageDisplay:
                    (record.achievementPercentage || 0).toFixed(2) + '%'
            }));

            this.errorMessage = undefined;
            this.applyFilters();

        } else if (error) {

            this.targets = [];
            this.filteredTargets = [];
            this.errorMessage = 'Unable to load Sales Target performance.';

            console.error(error);
        }

        this.isLoading = false;
    }

    // Search handler
    handleSearchChange(event) {
        this.searchTerm = event.target.value;
        this.applyFilters();
    }

    // Status filter handler
    handleStatusChange(event) {
        this.selectedStatus = event.detail.value;
        this.applyFilters();
    }

    // Apply search and status filter together
   
        applyFilters() {

            const search = this.searchTerm.trim().toLowerCase();

            this.filteredTargets = this.targets.filter(record => {

                const matchesSearch =
                    !search ||
                    (record.recordName || '').toLowerCase().includes(search) ||
                    (record.employeeName || '').toLowerCase().includes(search) ||
                    (record.notes || '').toLowerCase().includes(search);

                const matchesStatus =
                    this.selectedStatus === 'ALL' ||
                    record.targetStatus === this.selectedStatus;

                return matchesSearch && matchesStatus;
            });
        }


    // Refresh the Apex data
    async handleRefresh() {

        this.isRefreshing = true;
        this.errorMessage = undefined;

        try {

            await refreshApex(this.wiredTargetResult);

        } catch (error) {

            this.errorMessage = 'Unable to refresh Sales Target performance.';
            console.error(error);

        } finally {

            this.isRefreshing = false;
        }
    }

    // Display count
    get targetCount() {
        return this.filteredTargets.length;
    }
}
