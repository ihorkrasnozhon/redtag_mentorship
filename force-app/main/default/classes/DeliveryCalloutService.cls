public with sharing class DeliveryCalloutService {
    public static HttpResponse sendEngagement(String recordId, String jsonBody) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Delivery_Org_API/services/data/v60.0/sobjects/Engagement__c/Sales_Engagement_Id__c/' + recordId);
        req.setMethod('PATCH');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(jsonBody);
        Http http = new Http();

        return http.send(req);
    }

    public static HttpResponse getStaffingStatus(Id engagementId) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Delivery_Org_API/services/data/v60.0/sobjects/Engagement__c/Sales_Engagement_Id__c/' 
                        + engagementId + '?fields=Staffing_Status__c');
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');

        Http http = new Http();

        return http.send(req);
    }
}