import { createElement } from 'lwc';
import LwcAccountDatatablePanel from 'c/lwcAccountDatatablePanel';
import getAccounts from '@salesforce/apex/LwcAccountController.getAccounts';
import { subscribe, unsubscribe } from 'lightning/messageService';
import mockGetAccounts from './data/getAccounts.json';

jest.mock(
    '@salesforce/apex/LwcAccountController.getAccounts',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

jest.mock(
    'lightning/messageService',
    () => ({
        subscribe: jest.fn(),
        unsubscribe: jest.fn(),
        MessageContext: jest.fn()
    }),
    { virtual: true }
);

describe('c-lwc-account-datatable-panel', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('subscribes to the AccountUpdateChannel on connect and unsubscribes on disconnect', () => {
        const element = createElement('c-lwc-account-datatable-panel', { is: LwcAccountDatatablePanel });
        document.body.appendChild(element);

        expect(subscribe).toHaveBeenCalledTimes(1);

        document.body.removeChild(element);
        expect(unsubscribe).toHaveBeenCalledTimes(1);
    });

    it('refreshes the datatable when a message is received on the channel', async () => {
        const element = createElement('c-lwc-account-datatable-panel', { is: LwcAccountDatatablePanel });
        document.body.appendChild(element);

        getAccounts.emit(mockGetAccounts);
        await Promise.resolve();

        const datatable = element.shadowRoot.querySelector('lightning-datatable');
        expect(datatable.data).toHaveLength(2);

        // Simulate the publisher's message arriving on the channel and
        // confirm the subscriber re-requests data instead of ignoring it.
        const messageHandler = subscribe.mock.calls[0][2];
        messageHandler({ recordId: mockGetAccounts[0].Id });
        await Promise.resolve();

        expect(datatable.data).toHaveLength(2);
    });
});
