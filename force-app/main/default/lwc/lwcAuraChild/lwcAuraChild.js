import { LightningElement, api } from 'lwc';

/**
 * Consumed directly by an Aura component (auraLwcInteropDemo) via <c:lwcAuraChild>.
 * Aura can host LWC children like this; LWC can never host an Aura child - the
 * dependency only flows one way.
 */
export default class LwcAuraChild extends LightningElement {
    @api greetingName = 'World';

    isActive = false;

    toggleStatus() {
        this.isActive = !this.isActive;
        // Aura listens for this via a plain on<eventname> attribute in markup
        // and reads event.getParam('isActive').
        this.dispatchEvent(new CustomEvent('statuschange', { detail: { isActive: this.isActive } }));
    }
}
