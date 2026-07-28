import { LightningElement, api, wire } from 'lwc';


const COLUMNS = [
    { label: 'Name', fieldName: 'Name' },
];

export default class LwcChildAccountCard extends LightningElement {
    columns = COLUMNS;
    _contacts = [];
    @api
    get contacts() {
        return this._contacts;
    }

    set contacts(value) {
        this._contacts = value ? [...value] : [];
    }

}
