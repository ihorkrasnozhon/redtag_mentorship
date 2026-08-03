for (CronTrigger ct : [SELECT Id FROM CronTrigger WHERE CronJobDetail.Name IN ('Night Check', 'Week Check')]) {
    System.abortJob(ct.Id);
}