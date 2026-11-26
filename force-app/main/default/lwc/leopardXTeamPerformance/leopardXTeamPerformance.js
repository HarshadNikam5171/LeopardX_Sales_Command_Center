// Import Salesforce LWC functions.
import { LightningElement, wire } from 'lwc';

// Import our Apex controller method.
import getTeamPerformance from '@salesforce/apex/TeamPerformanceController.getTeamPerformance';

// Import refresh functionality for wired Apex data.
import { refreshApex } from '@salesforce/apex';

export default class LeopardXTeamPerformance extends LightningElement {

    // Stores the raw wired Apex response for refreshing.
    wiredPerformanceResult;

    // Holds the formatted employee performance records.
    performanceData = [];

    // Stores the search term entered by the manager.
    searchTerm = '';

    // Controls the loading spinner.
    isLoading = true;

    // Stores error messages if Apex fails.
    errorMessage;

    // Wire Apex to the component.
    @wire(getTeamPerformance)
    wiredPerformance(result) {

        // Save the complete wire response for refreshApex.
        this.wiredPerformanceResult = result;

        const { data, error } = result;

        if (data) {

            // Transform Apex data into display-ready records.
            this.performanceData = data.map((row, index) => {

                return {
                    ...row,

                    // Create a unique row key.
                    rowKey: row.employeeId,

                    // Display rank based on revenue sorting.
                    rank: index + 1,

                    // Format Indian Rupee values.
                    formattedRevenue: this.formatCurrency(row.wonRevenue),
                    formattedPipeline: this.formatCurrency(row.pipelineAmount),
                    formattedTarget: this.formatCurrency(row.approvedTarget),

                    // Format achievement percentage.
                    formattedAchievement:
                        (row.achievementPercent || 0).toFixed(1) + '%',

                    // Determine visual achievement status.
                    // Determine visual achievement status.
                    achievementClass: this.getAchievementClass(
                        row.achievementPercent
                    ),

                    // Determine whether the employee has an approved target.
                    hasTarget: row.approvedTarget > 0,

                    // Cap progress bar at 100% while retaining actual achievement.
                    // Generate a CSS class for the progress bar.
                    progressClass: this.getProgressClass(row.achievementPercent)
                };
            });

            this.errorMessage = undefined;
            this.isLoading = false;
        }

        else if (error) {

            // Store the error for display.
            this.errorMessage = this.getErrorMessage(error);

            this.performanceData = [];
            this.isLoading = false;
        }
    }

    // Update the search term when the manager types.
    handleSearch(event) {
    this.searchTerm = event.target.value;
    }

    // Format currency using Indian number grouping.
    formatCurrency(value) {

        return new Intl.NumberFormat('en-IN', {
            style: 'currency',
            currency: 'INR',
            maximumFractionDigits: 0
        }).format(value || 0);
    }

    // Assign a CSS class according to achievement.
    getAchievementClass(value) {

        if (value >= 100) {
            return 'achievement-high';
        }

        if (value >= 50) {
            return 'achievement-medium';
        }

        return 'achievement-low';
    }
            // Generate a progress bar CSS class.
        // Progress is rounded down to the nearest 10% interval.
        getProgressClass(value) {

            const percentage = Math.min(
                Math.max(value || 0, 0),
                100
            );

            const bucket = Math.floor(percentage / 10) * 10;

            return 'achievement-progress-fill progress-' + bucket;
        }

    // Extract a readable Salesforce error message.
    getErrorMessage(error) {

        if (error?.body?.message) {
            return error.body.message;
        }

        return 'Unable to load team performance data.';
    }

    // Refresh data from Salesforce.
    async handleRefresh() {

        this.isLoading = true;

        try {
            await refreshApex(this.wiredPerformanceResult);
        }
        catch (error) {
            this.errorMessage = this.getErrorMessage(error);
        }
        finally {
            this.isLoading = false;
        }
    }

    // True when there are records to display.
    get hasData() {
        return this.performanceData.length > 0;
    }

    // True when data is empty and no error occurred.
    get isEmpty() {
        return !this.isLoading &&
            !this.errorMessage &&
            !this.hasData;
    }

        // Calculate total team revenue from all employee rows.
    get totalRevenue() {
        return this.performanceData.reduce(
            (total, row) => total + (row.wonRevenue || 0), 0
        );
    }

    // Calculate total Closed Won deals across the team.
    get totalWonDeals() {
        return this.performanceData.reduce(
            (total, row) => total + (row.wonDeals || 0), 0
        );
    }

    // Calculate the total open pipeline.
    get totalPipeline() {
        return this.performanceData.reduce(
            (total, row) => total + (row.pipelineAmount || 0), 0
        );
    }

    // Calculate the total approved target.
    get totalTarget() {
        return this.performanceData.reduce(
            (total, row) => total + (row.approvedTarget || 0), 0
        );
    }

    // Calculate overall achievement against the combined target.
    get teamAchievement() {
        if (this.totalTarget === 0) {
            return 0;
        }

        return (this.totalRevenue / this.totalTarget) * 100;
    }

    // Prepare KPI values for the dashboard cards.
    get kpiCards() {
        return [
            {
                id: 'revenue',
                label: 'Team Revenue',
                value: this.formatCurrency(this.totalRevenue),
                subtitle: 'Closed Won revenue',
                icon: 'utility:money',
                cssClass: 'kpi-card revenue-card'
            },
            {
                id: 'deals',
                label: 'Won Deals',
                value: this.totalWonDeals.toLocaleString('en-IN'),
                subtitle: 'Closed Won opportunities',
                icon: 'utility:success',
                cssClass: 'kpi-card deals-card'
            },
            {
                id: 'pipeline',
                label: 'Open Pipeline',
                value: this.formatCurrency(this.totalPipeline),
                subtitle: 'Open opportunities',
                icon: 'utility:chart',
                cssClass: 'kpi-card pipeline-card'
            },
            {
                id: 'achievement',
                label: 'Target Achievement',
                value: this.teamAchievement.toFixed(1) + '%',
                subtitle: this.formatCurrency(this.totalTarget) + ' approved target',
                icon: 'utility:target',
                cssClass: 'kpi-card target-card'
            }
        ];
    }

        // Return employees matching the current search term.
    get filteredPerformanceData() {

        if (!this.searchTerm) {
            return this.performanceData;
        }

        const searchValue = this.searchTerm.toLowerCase().trim();

        return this.performanceData.filter(row =>
            row.employeeName.toLowerCase().includes(searchValue)
        );
    }

    // Check whether the search returned any employees.
    get hasFilteredData() {
        return this.filteredPerformanceData.length > 0;
    }

    // Prepare revenue data for the horizontal analytics chart.
    get revenueChartData() {

    if (!this.performanceData || this.performanceData.length === 0) {
        return [];
    }

    // Find the highest revenue to calculate relative bar widths.
    const maxRevenue = Math.max(
        ...this.performanceData.map(row => row.wonRevenue || 0)
    );

    return this.performanceData
        .filter(row => row.wonRevenue > 0)
        .map(row => {

            // Calculate relative width, avoiding division by zero.
            const percentage = maxRevenue > 0
                ? (row.wonRevenue / maxRevenue) * 100
                : 0;

            // Use CSS width buckets instead of dynamic inline styles.
            const bucket = Math.min(
                100,
                Math.ceil(percentage / 10) * 10
            );

            return {
                employeeId: row.employeeId,
                employeeName: row.employeeName,
                revenue: this.formatCurrency(row.wonRevenue),
                barClass: `revenue-bar-width-${bucket}`
            };
        });
    }  
    
    // Prepare approved target vs achieved revenue chart data.
get targetChartData() {

    if (!this.performanceData || this.performanceData.length === 0) {
        return [];
    }

    return this.performanceData
        .filter(row => row.approvedTarget > 0)
        .map(row => {

            // Calculate employee achievement against their approved target.
            const percentage = (row.wonRevenue / row.approvedTarget) * 100;

            // Limit the visual bar to 100% for the progress display.
            const cappedPercentage = Math.min(100, Math.max(0, percentage));

            // Convert percentage into CSS width buckets.
            const bucket = cappedPercentage > 0
                ? Math.ceil(cappedPercentage / 10) * 10
                : 0;

            return {
                employeeId: row.employeeId,
                employeeName: row.employeeName,
                target: this.formatCurrency(row.approvedTarget),
                achieved: this.formatCurrency(row.wonRevenue),
                percentage: percentage.toFixed(1),
                barClass: `target-achieved-width-${bucket}`
            };
        });
}
}
// 7.2 — Understand the key concepts
// Code	What it does
// @wire	Automatically retrieves Apex data reactively.
// data.map()	Transforms server records into UI-friendly records.
// Intl.NumberFormat('en-IN')	Formats amounts in Indian currency style.
// refreshApex()	Refreshes the wired Apex data without a page reload.
// getAchievementClass()	Applies different visual styles based on achievement.
// get hasData()	Getter used by the HTML to conditionally render content.