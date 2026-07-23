import { LightningElement, wire } from 'lwc';
import { subscribe, unsubscribe, MessageContext } from 'lightning/messageService';
import { refreshApex } from '@salesforce/apex';
import getAccounts from '@salesforce/apex/LwcAccountController.getAccounts';
import ACCOUNT_UPDATE_CHANNEL from '@salesforce/messageChannel/AccountUpdateChannel__c';

const COLUMNS = [
    { label: 'Name', fieldName: 'Name' },
    { label: 'Industry', fieldName: 'Industry' },
    { label: 'Annual Revenue', fieldName: 'AnnualRevenue', type: 'currency' }
];

/**
 * SUBSCRIBER. Has no parent/child relationship to the editor panel at all -
 * it only shares the Lightning Message Service channel. Any component on the
 * page (or even in a different part of the DOM tree) that subscribes to
 * AccountUpdateChannel__c gets notified the same way.
 */
export default class LwcAccountDatatablePanel extends LightningElement {
    columns = COLUMNS;
    accounts = [];
    accountsResult;
    subscription;

    @wire(MessageContext) messageContext;

    @wire(getAccounts)
    wiredAccounts(result) {
        this.accountsResult = result;
        this.accounts = result.data ?? [];
    }

    connectedCallback() {
        this.subscription = subscribe(this.messageContext, ACCOUNT_UPDATE_CHANNEL, () =>
            this.handleAccountUpdateMessage()
        );
    }

    disconnectedCallback() {
        unsubscribe(this.subscription);
        this.subscription = null;
    }

    handleAccountUpdateMessage() {
        refreshApex(this.accountsResult);
    }
}
