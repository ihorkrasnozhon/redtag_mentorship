// Run with: SFDX: Execute Anonymous Apex with Editor Contents
// Schedules the batch-in-batch chain to fire ~2 minutes from now. Watch
// Setup > Scheduled Jobs, then Setup > Apex Jobs once it fires.

Datetime runAt = Datetime.now().addMinutes(2);
String cronExpression =
    runAt.second() + ' ' + runAt.minute() + ' ' + runAt.hour() + ' ' + runAt.day() + ' ' + runAt.month() + ' ? ' + runAt.year();

System.schedule('ApexAsyncAccountScheduler Demo', cronExpression, new ApexAsyncAccountScheduler());
