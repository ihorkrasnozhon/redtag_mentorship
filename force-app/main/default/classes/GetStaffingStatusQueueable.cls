public class GetStaffingStatusQueueable implements Queueable, Database.AllowsAllCallouts {
        private List<Id> engagementIds;

    public void execute(QueueableContext context) {
        List<Engagement__c> engagementsToUpdate = new List<Engagement__c>();

        for (Id engagementId : engagementIds) {
            try {
                HttpResponse res = DeliveryCalloutService.getStaffingStatus(engagementId);

                if (res.getStatusCode() == 200 || res.getStatusCode() == 201) {
                    Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                    String remoteStatus = (String) responseMap.get('Staffing_Status__c');

                    engagementsToUpdate.add(new Engagement__c(
                        Id = engagementId,
                        Staffing_Status__c = remoteStatus,
                        Last_Sync_Status__c = 'Success',
                        Last_Sync_Date__c = System.now(),
                        Last_Sync_Error__c = null
                    ));
                } else {
                    String errorMsg = res.getStatusCode() + ': ' + res.getBody();
                    DeliveryIntegrationService.recordSyncError(engagementId, errorMsg);
                }
            } catch (Exception e) {
                String errorMsg = 'unreachable: ' + e.getMessage();
                DeliveryIntegrationService.recordSyncError(engagementId, errorMsg);
            }
        }

        if (!engagementsToUpdate.isEmpty()) {
            update engagementsToUpdate;
        }
    }        
}