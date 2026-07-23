({
    handleStatusChange: function (component, event) {
        var isActive = event.getParam('isActive');
        component.set('v.lastStatus', isActive);
    }
});
