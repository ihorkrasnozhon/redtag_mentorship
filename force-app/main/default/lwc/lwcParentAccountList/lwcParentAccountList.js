import { LightningElement, wire } from 'lwc';
import getAccounts from '@salesforce/apex/LwcAccountController.getAccounts';
import errorLoadingAccounts from '@salesforce/label/c.Error_loading_accounts';

/**
 * PARENT. Owns the @wire, the full unfiltered list, and the filter text.
 * Recomputes the filtered list whenever the wired data or the filter text
 * changes, and passes only the FILTERED collection down to the child via
 * its @api getter/setter - the child never talks to Apex and never sees
 * the unfiltered data.
 */
export default class LwcParentAccountList extends LightningElement {
    allAccounts = [];
    error;
    nameFilter = '';
    industryFilter = '';
    label = {
        errorLoadingAccounts
    };

    @wire(getAccounts)
    wiredAccounts(result) {
        this.allAccounts = result.data ?? [];
        this.error = result.error;
    }

    handleNameFilterChange(event) {
        this.nameFilter = event.target.value;
    }
    handleIndustryFilterChange(event) {
        this.industryFilter = event.target.value;
    }

    get filteredAccounts() {
        if (!this.nameFilter && !this.industryFilter) {
            return this.allAccounts;
        }
        const nameNeedle = this.nameFilter.toLowerCase();
        const industryNeedle = this.industryFilter.toLowerCase();
        return this.allAccounts.filter(
            acc =>
                (acc.Name ?? '').toLowerCase().includes(nameNeedle) &&
                (acc.Industry ?? '').toLowerCase().includes(industryNeedle)
        );
    }
}
