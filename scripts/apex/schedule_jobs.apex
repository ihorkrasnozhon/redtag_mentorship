for (CronTrigger ct : [SELECT Id FROM CronTrigger WHERE CronJobDetail.Name IN ('Night Check', 'Week Check')]) {
    System.abortJob(ct.Id);
}

System.schedule('Night Check', '0 0 0 * * ?', new EngagementHealthBatch());
System.schedule('Week Check', '0 0 0 ? * SAT', new EngagementHousekeepingBatch());