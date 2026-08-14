public class SendEscalatedCasesBatch implements Database.Batchable<sObject>, Database.AllowsCallouts, Database.Stateful, Schedulable {
    
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new SendEscalatedCasesBatch(), 50);
    }
    
    private DateTime startTime;
    private Integer totalProcessed = 0;
    private Integer totalFailed = 0;

    private List<String> failedRecordsIds = new List<String>();


    public Database.QueryLocator start(Database.BatchableContext bc) {
        this.startTime = System.now();

        return Database.getQueryLocator([
            SELECT Id, Subject, Description, Priority FROM Case WHERE IsClosed=FALSE AND SLA_Escalated__c = TRUE AND Is_Sent_To_Delivery__c = FALSE
        ]);
    }


    public void execute(Database.BatchableContext bc, List<Case> cases) {
        List<DeliveryRequestDTO> payload = new List<DeliveryRequestDTO>();
        Map<Id, Case> caseMap = new Map<Id, Case>(cases);

        for(Case c: cases) {
            payload.add(new DeliveryRequestDTO(c));
        }

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Delivery_Org_API/services/apexrest/CasesInbound/');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(payload));

        Http http = new Http();
        try {
            HttpResponse res = http.send(req);

            if(res.getStatusCode()==200) {
                DeliveryResponseDTO resDTO = (DeliveryResponseDTO) JSON.deserialize(
                    res.getBody(),
                    DeliveryResponseDTO.class
                );

                List<Case> casesToUpdate  =new List<Case>();

                if(!resDTO.successfulSalesIds.isEmpty()) {
                    for(String successId: resDTO.successfulSalesIds) {
                        Case c = caseMap.get(successId);
                        c.Is_Sent_To_Delivery__c = true;
                        casesToUpdate.add(c);
                    }
                    this.totalProcessed+=resDTO.successfulSalesIds.size();
                }

                if(!resDTO.failedSalesIdsWithReason.isEmpty()) {
                    for(String failedId: resDTO.failedSalesIdsWithReason.keySet()) {
                        this.totalFailed++;
                        String reason = resDTO.failedSalesIdsWithReason.get(failedId);
                        this.failedRecordsIds.add('ID: ' + failedId + ' failed | Reason: ' + reason);
                    }
                }

                if(!casesToUpdate.isEmpty()) {
                    update casesToUpdate;
                }
            } else {
                for(Case c: cases) {
                    this.totalFailed++;
                    this.failedRecordsIds.add('ID: ' + c.Id + ' failed | HTTP Error ' + res.getStatusCode() + ': ' + res.getBody());
                }
            }
        } catch (Exception e) {
            for(Case c: cases) {
                this.totalFailed++;
                this.failedRecordsIds.add('ID: ' + c.Id + ' failed | Exceptin ' + e.getMessage());
            }
        }
    }


    public void finish(Database.BatchableContext bc) {
        Batch_Log__c log = new Batch_Log__c();
        log.Start_Time__c = this.startTime;
        log.Finish_Time__c = System.now();
        log.Processed_Count__c = this.totalProcessed;
        log.Failed_Count__c = this.totalFailed;

        if(!this.failedRecordsIds.isEmpty()) {
            String failedCases  = String.join(this.failedRecordsIds, '\n');
            log.Failed_Record_Ids__c = failedCases;
        }

        insert log;
    }
}