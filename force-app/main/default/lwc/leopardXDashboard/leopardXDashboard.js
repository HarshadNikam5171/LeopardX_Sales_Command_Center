import { LightningElement , wire } from 'lwc';
import getDashboardSummary from '@salesforce/apex/SalesOverviewController.getDashboardSummary';

export default class LeopardXDashboard extends LightningElement {

        // Dashboard data received from Apex
    summary = {};

    // Track loading state
    isLoading = true;

    // Store Apex error message
    errorMessage;

    get hasSummary() {
    return this.summary &&
        Object.keys(this.summary).length > 0;
}

        // Retrieve dashboard summary from Apex
    @wire(getDashboardSummary)          //Connects to Apex
    wiredSummary({ data, error }) {     //Receives Apex response

        if (data) {
            this.summary = data;        //Stores returned DTO
            this.errorMessage = undefined;
            this.isLoading = false;     //Ends loading state
        }
        else if (error) {
            this.errorMessage =         //	Stores error information
                error.body?.message || 'Unable to load dashboard data.';

            this.isLoading = false;         //Ends loading state
        }
    }

    // Default page when the application loads
    activeView = 'overview';

    // Navigation configuration
    _navigationItems = [
        {
            name: 'overview',
            label: 'Sales Overview',
            icon: 'utility:dashboard'
        },
        {
            name: 'opportunities',
            label: 'Opportunities',
            icon: 'standard:opportunity'
        },
        {
            name: 'targets',
            label: 'Sales Targets',
            icon: 'standard:goals'
        },
        {
            name: 'visits',
            label: 'Sales Visits',
            icon: 'standard:event'
        },
        {
            name: 'performance',
            label: 'Team Performance',
            icon: 'standard:team_member'
        }
    ];

    // Add active styling to the selected navigation item
    get navigationItems() {
        return this._navigationItems.map(item => ({
            ...item,
            cssClass: item.name === this.activeView
                ? 'nav-item active'
                : 'nav-item'
        }));
    }

    // Update the selected page
    handleNavigation(event) {
        this.activeView = event.currentTarget.dataset.view;
    }

    // Page visibility getters
    get isOverview() {
        return this.activeView === 'overview';
    }

    get isOpportunities() {
        return this.activeView === 'opportunities';
    }

    get isTargets() {
        return this.activeView === 'targets';
    }

    get isVisits() {
        return this.activeView === 'visits';
    }

    get isPerformance() {
        return this.activeView === 'performance';
    }
}
