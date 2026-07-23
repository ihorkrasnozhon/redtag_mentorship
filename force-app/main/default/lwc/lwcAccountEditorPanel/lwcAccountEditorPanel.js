import { LightningElement, wire } from 'lwc';
import { publish, MessageContext } from 'lightning/messageService';
import { refreshApex } from '@salesforce/apex';
import getAccounts from '@salesforce/apex/LwcAccountController.getAccounts';
import updateAccountName from '@salesforce/apex/LwcAccountController.updateAccountName';
import ACCOUNT_UPDATE_CHANNEL from '@salesforce/messageChannel/AccountUpdateChannel__c';

/**
 * PUBLISHER. Edits an Account, then publishes on a Lightning Message Service
 * channel. This is genuinely decoupled bus-style pub/sub - the subscriber
 * (lwcAccountDatatablePanel) does not have to be a parent, child, or even
 * sibling of this component; it just needs to be on the same message context.
 */
export default class LwcAccountEditorPanel extends LightningElement {
    @wire(MessageContext) messageContext;

    accountsResult;
    accountOptions = [];
    selectedAccountId;
    newName = '';

    @wire(getAccounts)
    wiredAccounts(result) {
        this.accountsResult = result;
        this.accountOptions = (result.data ?? []).map((acc) => ({ label: acc.Name, value: acc.Id }));
    }

    handleAccountSelect(event) {
        this.selectedAccountId = event.detail.value;
    }

    handleNewNameChange(event) {
        this.newName = event.target.value;
    }

    async handleSave() {
        if (!this.selectedAccountId || !this.newName) {
            return;
        }

        await updateAccountName({ accountId: this.selectedAccountId, newName: this.newName });
        await refreshApex(this.accountsResult);

        // Anyone listening on this channel (e.g. the datatable panel) refreshes now.
        publish(this.messageContext, ACCOUNT_UPDATE_CHANNEL, { recordId: this.selectedAccountId });

        this.newName = '';
    }
}
