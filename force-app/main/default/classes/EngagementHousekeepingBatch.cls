public with sharing class EngagementHousekeepingBatch implements Database.Batchable<SObject>, Schedulable, Database.Stateful {
    private Datetime startTime;
    private Integer recordsProcessed = 0;
    private Integer recordsFailed = 0;
    private List<String> failedIds = new List<String>();

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new EngagementHousekeepingBatch());
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        this.startTime = Datetime.now();
        Datetime thresholdDate = startTime.addDays(-7);

        return Database.getQueryLocator([SELECT Id, LastModifiedDate FROM Engagement__c WHERE LastModifiedDate<:thresholdDate]);
    }

    public void execute(Database.BatchableContext bc, List<Engagement__c> scope) {
        List<Database.SaveResult> results = Database.update(scope,false);
        this.recordsProcessed +=scope.size();

        for (Integer i = 0; i< results.size(); i++) {
            if(!results[i].isSuccess()) {
                this.recordsFailed++;
                this.failedIds.add(scope[i].Id);
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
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