public with sharing class CaseSlaEvaluationBatch
    implements Database.Batchable<SObject>, Database.Stateful {

    private Datetime startTime;

    private Integer recordsProcessed = 0;
    private Integer recordsFailed = 0;
    private Integer recordsEscalated = 0;

    private List<String> failedIds = new List<String>();

    private Id businessHoursId;


    public Database.QueryLocator start(Database.BatchableContext bc) {
        startTime = System.now();

        businessHoursId = [
            SELECT Id
            FROM BusinessHours
            WHERE IsDefault = true
            LIMIT 1
        ].Id;

        return Database.getQueryLocator([
            SELECT Id,
                   Priority,
                   Status,
                   LastModifiedDate,
                   SLA_Status__c,
                   SLA_Escalated__c,
                   SLA_Last_Evaluated__c
            FROM Case
            WHERE IsClosed = false
        ]);
    }


    public void execute(
        Database.BatchableContext bc,
        List<Case> scope
    ) {
        Set<Id> caseIds = new Set<Id>();

        for (Case c : scope) {
            caseIds.add(c.Id);
        }


        List<CaseMilestone> milestones = [
            SELECT Id,
                   CaseId,
                   StartDate,
                   TargetDate,
                   IsViolated,
                   MilestoneType.Name
            FROM CaseMilestone
            WHERE CaseId IN :caseIds
        ];


        Map<Id, CaseMilestone> milestoneByCase =
            new Map<Id, CaseMilestone>();

        for (CaseMilestone milestone : milestones) {
            if (milestone.MilestoneType.Name == 'Case Processing') {
                milestoneByCase.put(
                    milestone.CaseId,
                    milestone
                );
            }
        }


        List<Case> casesToUpdate = new List<Case>();


        for (Case c : scope) {

            CaseMilestone milestone =
                milestoneByCase.get(c.Id);

            if (milestone == null) {
                continue;
            }


            CaseSlaEvaluator.Result result =
                CaseSlaEvaluator.evaluate(
                    c,
                    milestone,
                    businessHoursId,
                    System.now()
                );


            Boolean newEscalation =
                result.shouldEscalate &&
                !c.SLA_Escalated__c;


            Case caseToUpdate = new Case(
                Id = c.Id,

                SLA_Status__c =
                    String.valueOf(result.status),

                SLA_Escalated__c =
                    c.SLA_Escalated__c ||
                    result.shouldEscalate,

                SLA_Last_Evaluated__c =
                    System.now()
            );


            casesToUpdate.add(caseToUpdate);


            if (newEscalation) {
                recordsEscalated++;
            }
        }

        if (!casesToUpdate.isEmpty()) {

            List<Database.SaveResult> results =
                Database.update(casesToUpdate, false);


            recordsProcessed += casesToUpdate.size();


            for (Integer i = 0; i < results.size(); i++) {

                if (!results[i].isSuccess()) {

                    recordsFailed++;

                    failedIds.add(
                        String.valueOf(
                            casesToUpdate[i].Id
                        )
                    );


                    for (Database.Error err :
                        results[i].getErrors()
                    ) {

                        System.debug(
                            'Case ' +
                            casesToUpdate[i].Id +
                            ': ' +
                            err.getMessage()
                        );
                    }
                }
            }
        }
    }


    public void finish(Database.BatchableContext bc) {

        Batch_Log__c log = new Batch_Log__c(
            Start_Time__c = startTime,
            Finish_Time__c = System.now(),
            Processed_Count__c = recordsProcessed,
            Failed_Count__c = recordsFailed,
            Failed_Record_Ids__c =
                String.join(failedIds, ', ')
        );

        Database.insert(log, false);
    }
}