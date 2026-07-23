import { LightningElement, api } from 'lwc';

const COLUMNS = [
    { label: 'Name', fieldName: 'Name' },
    { label: 'Industry', fieldName: 'Industry' },
    { label: 'Annual Revenue', fieldName: 'AnnualRevenue', type: 'currency' }
];

/**
 * CHILD. Pure display component - receives the (already filtered) collection
 * through an @api getter/setter pair and just renders it. All filtering
 * logic lives in the parent; every time the parent hands down a new array
 * reference (e.g. the filter text changed), the setter below fires and the
 * table updates. This is the getter/setter pattern for parent -> child
 * collection refresh.
 */
export default class LwcChildAccountCard extends LightningElement {
    columns = COLUMNS;
    _accounts = [];

    @api
    get accounts() {
        return this._accounts;
    }

    set accounts(value) {
        // Clone defensively - never hold a live reference to the parent's array.
        this._accounts = value ? [...value] : [];
    }
}
