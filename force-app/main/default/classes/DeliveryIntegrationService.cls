public with sharing class DeliveryIntegrationService {

    @future(callout=true)
    public static void sendEngagementToDeliveryAsync(Set<Id> engagementIds) {
        sendEngagementToDelivery(engagementIds);
    }

    public static void sendEngagementToDelivery(Set<Id> engagementIds) {
        List<Engagement__c> engagementsToSend = [
            SELECT Id, Name, Flow_Created_Accounts_Count__c, Total_Accounts_Count__c
            FROM Engagement__c 
            WHERE Id IN :engagementIds
        ];

        List<Engagement__c> engagementsToUpdate = new List<Engagement__c>();

        for (Engagement__c eng : engagementsToSend) {
            Map<String, Object> payload = new Map<String, Object>();
            payload.put('Name', eng.Name);
            //payload.put('Sales_Engagement_Id__c', eng.Id); 
            
            if (eng.Flow_Created_Accounts_Count__c != null) {
                payload.put('Flow_Created_Accounts_Count__c', eng.Flow_Created_Accounts_Count__c);
            }
            if (eng.Total_Accounts_Count__c != null) {
                payload.put('Total_Accounts_Count__c', eng.Total_Accounts_Count__c);
            }

            String jsonBody = JSON.serialize(payload);

            HttpRequest req = new HttpRequest();
            req.setEndpoint('callout:Delivery_Org_API/services/data/v60.0/sobjects/Engagement__c/Sales_Engagement_Id__c/' + eng.Id);
            req.setMethod('PATCH');
            req.setHeader('Content-Type', 'application/json');
            req.setBody(jsonBody);

            Http http = new Http();
            Engagement__c recordToUpdate = new Engagement__c(Id = eng.Id);

            HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200 || res.getStatusCode() == 201) {
                    recordToUpdate.Last_Sync_Status__c = 'Delivered';
                    recordToUpdate.Last_Sync_Date__c = System.now();
                    recordToUpdate.Last_Sync_Error__c = null;
                } else {
                    recordToUpdate.Last_Sync_Status__c = 'Failed';
                    recordToUpdate.Last_Sync_Date__c = System.now();
                    recordToUpdate.Last_Sync_Error__c = res.getStatusCode() + ': ' + res.getBody();
                }
            
            System.debug('STATUS CODE: ' + res.getStatusCode());
            System.debug('RESPONSE BODY: ' + res.getBody());

            engagementsToUpdate.add(recordToUpdate);
            update engagementsToUpdate;
        }
    }

    @InvocableMethod(label='Get Staffing Status from Delivery')
    public static List<String> getStaffingStatusFromDelivery(List<Id> engagementIds) {
        Id engagementId = engagementIds[0];
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Delivery_Org_API/services/data/v60.0/sobjects/Engagement__c/Sales_Engagement_Id__c/' 
                        + engagementId + '?fields=Staffing_Status__c');
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');

        Http http = new Http();

        try {
            HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200 || res.getStatusCode() == 201) {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                String remoteStatus = (String) responseMap.get('Staffing_Status__c');

                Engagement__c eng = new Engagement__c(
                    Id = engagementId,
                    Staffing_Status__c = remoteStatus,
                    Last_Sync_Status__c = 'Success',
                    Last_Sync_Date__c = System.now(),
                    Last_Sync_Error__c = null
                );
                update eng;

                return new List<String>{ 'status updated: ' + remoteStatus };
            } 
            else {
                String errorMsg = res.getStatusCode() + ': ' + res.getBody();
                recordSyncError(engagementId, errorMsg);
                return new List<String>{ 'returned an error: ' + res.getStatusCode() };
            }
        } 
        catch (Exception e) {
            String errorMsg = 'unreachable: ' + e.getMessage();
            recordSyncError(engagementId, errorMsg);
            return new List<String>{ 'unreachable org' };
        }
    }

    private static void recordSyncError(Id engagementId, String errorMessage) {
        Engagement__c eng = new Engagement__c(
            Id = engagementId,
            Last_Sync_Status__c = 'Failed',
            Last_Sync_Date__c = System.now(),
            Last_Sync_Error__c = errorMessage
        );
        update eng;
    }
}


//TODO action for sending engagement
//TODO US3