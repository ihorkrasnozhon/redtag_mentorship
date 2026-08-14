public with sharing class DeliveryIntegrationService {

    public static void sendEngagementToDeliveryAsync(Set<Id> engagementIds) {
        System.enqueueJob( new SendEngagementQueueable(engagementIds));
    }

    public static void sendEngagementToDelivery(Set<Id> engagementIds) {
        List<Engagement__c> engagementsToSend = [
            SELECT Id,
                Name,
                Flow_Created_Accounts_Count__c,
                Total_Accounts_Count__c
            FROM Engagement__c
            WHERE Id IN :engagementIds
        ];

        List<Map<String, Object>> records = new List<Map<String, Object>>();

        for (Engagement__c engagement : engagementsToSend) {
            records.add(new Map<String, Object>{
                'method' => 'PATCH',
                'url' => '/services/data/v60.0/sobjects/Engagement__c/Sales_Engagement_Id__c/' + engagement.Id,
                'referenceId' => 'Engagement_' + engagement.Id,
                'body' => new EngagementRequestDTO(engagement)
            });
        }

        HttpResponse res =
            DeliveryCalloutService.sendEngagements(records);

        Boolean success =
            res.getStatusCode() >= 200 &&
            res.getStatusCode() < 300;

        List<Engagement__c> engagementsToUpdate =
            new List<Engagement__c>();

        for (Engagement__c engagement : engagementsToSend) {
            engagementsToUpdate.add(new Engagement__c(
                Id = engagement.Id,
                Last_Sync_Status__c = success ? 'Delivered' : 'Failed',
                Last_Sync_Date__c = System.now(),
                Last_Sync_Error__c = success
                    ? null
                    : res.getStatusCode() + ': ' + res.getBody()
            ));
        }

        update engagementsToUpdate;
    }

    @InvocableMethod(label='Get Staffing Status from Delivery')
    public static List<String> getStaffingStatusFromDelivery(List<Id> engagementIds) {
        List<String> results = new List<String>();

        if(engagementIds==null || engagementIds.isEmpty()){
            return results;
        }

        System.enqueueJob(new GetStaffingStatusQueueable(engagementIds));

        for(Id engId: engagementIds) {
            results.add('Sync queued for: '+engId);
        }
        return results;
    }

    public static void recordSyncError(Id engagementId, String errorMessage) {
        Engagement__c eng = new Engagement__c(
            Id = engagementId,
            Last_Sync_Status__c = 'Failed',
            Last_Sync_Date__c = System.now(),
            Last_Sync_Error__c = errorMessage
        );
        update eng;
    }
}