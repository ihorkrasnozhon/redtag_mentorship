public with sharing class EngagementHealthBatch implements Database.Batchable<sObject>, Schedulable, Database.Stateful {
    
    private Datetime startTime;
    private Integer recordsProcessed = 0;
    private Integer recordsFailed = 0;
    private List<String> failedIds = new List<String>();
    
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new EngagementHealthBatch());
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        this.startTime  = Datetime.now();
        return Database.getQueryLocator([
            SELECT Id, Total_Accounts_Count__c, Flow_Created_Accounts_Count__c, (SELECT Id, Created_From_Flow__c FROM Accounts__r) FROM Engagement__c
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Engagement__c> scope) {
        for (Engagement__c e: scope) {
            Integer totalAccounts = 0;
            Integer flowAccounts = 0;

            if(e.Accounts__r != null) {
                totalAccounts = e.Accounts__r.size();

                for(Account a: e.Accounts__r) {
                    if(a.Created_From_Flow__c == true) {
                        flowAccounts++;
                    }
                }
            }

            e.Total_Accounts_Count__c = totalAccounts;
            e.Flow_Created_Accounts_Count__c = flowAccounts;
        }

        List<Database.SaveResult> results = Database.update(scope, false);

        this.recordsProcessed += scope.size();

        for (Integer i =0; i< results.size(); i++) {
            if (!results[i].isSuccess()) {
                this.recordsFailed++;
                this.failedIds.add(scope[i].id);
                for (Database.Error err: results[i].getErrors()) {
                    System.debug(scope[i].Id + ':' + err.getMessage());
                }
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('batch finished');

        Batch_Log__c log = new Batch_Log__c(
            Start_Time__c = this.startTime,
            Finish_Time__c = Datetime.now(),
            Processed_Count__c = this.recordsProcessed,
            Failed_Count__c = this.recordsFailed,
            Failed_Record_Ids__c = String.join(this.failedIds, ', ')
        );

        Database.insert(log, false);
    }
}