@IsTest
private class ApexAsyncSchedulerTest {
    @TestSetup
    static void makeData() {
        Account acc = new Account(Name = 'Scheduler Demo Account');
        insert acc;
        insert new Contact(LastName = 'Scheduler Demo Contact', AccountId = acc.Id);
    }

    // Test.stopTest() does NOT actually invoke a Schedulable's execute() just
    // because a job was registered with System.schedule - it only proves the
    // CronTrigger got created correctly. So scheduling and business logic are
    // tested separately, which is also the standard pattern for Schedulable
    // Apex.
    //
    // Uses a job name distinct from scripts/apex/schedulerDemo.apex
    // ("ApexAsyncAccountScheduler Demo") on purpose - anonymous Apex runs
    // aren't rolled back like tests are, so a real demo run's CronTrigger
    // can still be sitting in the org (with State=WAITING) when this test
    // runs, and Salesforce refuses to schedule two jobs with the same name.
    @IsTest
    static void schedulingRegistersTheExpectedCronTrigger() {
        String cronExpression = '0 0 0 15 3 ? 2099';

        Test.startTest();
        String jobId = System.schedule('ApexAsyncAccountScheduler AutomatedTest', cronExpression, new ApexAsyncAccountScheduler());
        Test.stopTest();

        CronTrigger ct = [SELECT CronExpression FROM CronTrigger WHERE Id = :jobId];
        Assert.areEqual(cronExpression, ct.CronExpression, 'Scheduled cron expression should match what was submitted.');
    }

    @IsTest
    static void executeStartsTheOuterInnerBatchChain() {
        Test.startTest();
        new ApexAsyncAccountScheduler().execute(null);
        Test.stopTest();

        List<String> log = ApexAsyncOuterBatch.executionLog;
        Assert.isTrue(log.contains('Outer batch finished'), 'Scheduler should have started the outer batch.');
        Assert.isTrue(log.contains('Inner batch finished'), 'Outer batch should have chained to the inner batch.');
    }
}
