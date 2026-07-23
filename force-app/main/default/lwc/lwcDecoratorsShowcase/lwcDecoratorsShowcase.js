import { LightningElement, track, wire } from 'lwc';
import getAccounts from '@salesforce/apex/LwcAccountController.getAccounts';

/**
 * Focused examples of @wire and @track - each one also console.logs so you
 * can see exactly when it fires in the browser dev tools.
 * (@api getter/setter is demonstrated separately by lwcParentAccountList /
 * lwcChildAccountCard, in a real parent-filters/child-displays shape.)
 */
export default class LwcDecoratorsShowcase extends LightningElement {
    // --- @wire: property form -------------------------------------------
    // The wire service assigns { data, error } straight onto this property.
    @wire(getAccounts) wiredAccounts;

    get wiredAccountsCount() {
        return this.wiredAccounts?.data?.length ?? 0;
    }

    // --- @wire: function form -------------------------------------------
    // Same wire, as a function body instead of a plain property, so extra
    // logic (here: a console.log) can run whenever the data/error arrives.
    @wire(getAccounts)
    wiredAccountsFunction({ data, error }) {
        if (data) {
            console.log('[@wire function form] accounts loaded:', data.length);
        } else if (error) {
            console.log('[@wire function form] error:', error);
        }
    }

    // --- @track: reactivity for nested mutation --------------------------
    // Reassigning `this.counter = { value: this.counter.value + 1 }` would
    // rerender WITHOUT @track. @track is only needed because increment()
    // mutates a *nested* field on the same object reference.
    @track counter = { value: 0 };

    increment() {
        this.counter.value++;
        console.log('[@track] counter.value is now', this.counter.value);
    }
}
