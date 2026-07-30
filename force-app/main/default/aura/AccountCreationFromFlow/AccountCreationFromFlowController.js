({
    init : function(component) {
        var flow = component.find("flowData");
        flow.startFlow("Account_Creation");
    },

    handleStatusChange : function(component, event) {
        var status = event.getParam("status");
        if(status === "FINISHED" || status === "FINISHED_SCREEN"){
            var homeEvent = $A.get("e.force:navigateToObjectHome");
            if(homeEvent){
                homeEvent.setParams({scope : "Account"});
                homeEvent.fire();
            }
        }
    }
})