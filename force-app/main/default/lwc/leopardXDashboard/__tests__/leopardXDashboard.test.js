
import { createElement } from 'lwc';
import LeopardXDashboard from 'c/leopardXDashboard';

describe('c-leopard-x-dashboard', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('renders the dashboard component', () => {
        const element = createElement('c-leopard-x-dashboard', {
            is: LeopardXDashboard
        });

        document.body.appendChild(element);

        expect(element).toBeTruthy();
    });
});
