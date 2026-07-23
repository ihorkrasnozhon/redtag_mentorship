import { createElement } from 'lwc';
import LwcDecoratorsShowcase from 'c/lwcDecoratorsShowcase';
import getAccounts from '@salesforce/apex/LwcAccountController.getAccounts';
import mockGetAccounts from './data/getAccounts.json';

jest.mock(
    '@salesforce/apex/LwcAccountController.getAccounts',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

describe('c-lwc-decorators-showcase', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.restoreAllMocks();
    });

    it('reflects @wire data on the property form', async () => {
        const element = createElement('c-lwc-decorators-showcase', { is: LwcDecoratorsShowcase });
        document.body.appendChild(element);

        getAccounts.emit(mockGetAccounts);
        await Promise.resolve();

        const text = element.shadowRoot.querySelector('p').textContent;
        expect(text).toContain('2');
    });

    it('logs via console.log in the @wire function form', async () => {
        jest.spyOn(console, 'log').mockImplementation(() => {});
        const element = createElement('c-lwc-decorators-showcase', { is: LwcDecoratorsShowcase });
        document.body.appendChild(element);

        getAccounts.emit(mockGetAccounts);
        await Promise.resolve();

        expect(console.log).toHaveBeenCalledWith('[@wire function form] accounts loaded:', 2);
    });

    it('increments the @track counter by mutating a nested property', async () => {
        jest.spyOn(console, 'log').mockImplementation(() => {});
        const element = createElement('c-lwc-decorators-showcase', { is: LwcDecoratorsShowcase });
        document.body.appendChild(element);

        const button = element.shadowRoot.querySelector('lightning-button');
        button.click();
        await Promise.resolve();

        const paragraphs = element.shadowRoot.querySelectorAll('p');
        const counterParagraph = Array.from(paragraphs).find((p) => p.textContent.includes('@track counter'));
        expect(counterParagraph.textContent).toContain('1');
        expect(console.log).toHaveBeenCalledWith('[@track] counter.value is now', 1);
    });
});
