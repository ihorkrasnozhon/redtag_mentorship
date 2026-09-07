public with sharing class DeliveryCalloutService {
    public static HttpResponse sendEngagements(List<Map<String, Object>> records) {
        HttpRequest req = new HttpRequest();

        req.setEndpoint(
            'callout:Delivery_Org_API/services/data/v60.0/composite'
        );

        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');

        req.setBody(JSON.serialize(new Map<String, Object>{
            'allOrNone' => false,
            'compositeRequest' => records
        }));

        return new Http().send(req);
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