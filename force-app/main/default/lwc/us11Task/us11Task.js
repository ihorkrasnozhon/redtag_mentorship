import { LightningElement, wire, api } from 'lwc';
import getContacts from '@salesforce/apex/LwcAccountController.getContacts';

export default class LwcParentAccountList extends LightningElement {
    @api recordId;
    allContacts = [];
    error;
    nameFilter = '';


    @wire(getContacts, {accountId: '$recordId'})
    wiredContacts(result) {
        this.wiredContactsResult = result;
        this.allContacts = result.data ?? [];
        this.error = result.error;
    }

    handleNameFilterChange(event) {
        this.nameFilter = event.target.value;
    }

    get filteredContacts() {
        if (!this.nameFilter) {
            return this.allContacts;
        }
        const needle = this.nameFilter.toLowerCase();
        return this.allContacts.filter((con) => (con.Name ?? '').toLowerCase().includes(needle));
    }
}
