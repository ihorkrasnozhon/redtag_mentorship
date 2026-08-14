@RestResource(urlMapping='/CasesInbound/*')
global with sharing class CasesInboundRestService {

    @HttpPost
    global static CasesResponseDTO receiveCases() {
        RestRequest req = RestContext.request;
        String requestBody = req.requestBody.toString();
        CasesResponseDTO response = new CasesResponseDTO();

        if (String.isBlank(requestBody)) {
            RestContext.response.statusCode = 400;
            response.message = 'Empty request body';
            return response;
        }

        try {
            List<CasesRequestDTO> incomingDataList = (List<CasesRequestDTO>) JSON.deserialize(
                requestBody, 
                List<CasesRequestDTO>.class
            );

            List<Case> casesToUpsert = new List<Case>();

            for (CasesRequestDTO data : incomingDataList) {
                Case c = new Case();
                c.Subject = data.subject;
                c.Description = data.description;
                c.Priority = data.priority;
                c.Sales_Case_ID__c = data.salesCaseId;
                c.Origin = 'Sales ORG';
                casesToUpsert.add(c);
            }

            List<Database.UpsertResult> results = Database.upsert(
                casesToUpsert, 
                Case.Fields.Sales_Case_ID__c, 
                false
            );

            for (Integer i = 0; i < results.size(); i++) {
                String salesId = casesToUpsert[i].Sales_Case_ID__c;
                Database.UpsertResult res = results[i];

                if (res.isSuccess()) {
                    response.successfulSalesIds.add(salesId);
                } else {
                    String errorMsg = '';
                    for (Database.Error err : res.getErrors()) {
                        errorMsg += err.getMessage() + ' ';
                    }
                    response.failedSalesIdsWithReason.put(salesId, errorMsg.trim());
                }
            }

            RestContext.response.statusCode = 200;
            response.message = 'Processed ' + casesToUpsert.size() + ' cases.';
            return response;

        } catch (Exception e) {
            RestContext.response.statusCode = 500;
            response.message = 'Fatal Error: ' + e.getMessage();
            return response;
        }
    }
}