/**
 * This class contains unit tests for validating the behavior of Apex classes
 * and triggers.
 *
 * Unit tests are class methods that verify whether a particular piece
 * of code is working properly. Unit test methods take no arguments,
 * commit no data to the database, and are flagged with the testMethod
 * keyword in the method definition.
 *
 * All test methods in an org are executed whenever Apex code is deployed
 * to a production org to confirm correctness, ensure code
 * coverage, and prevent regressions. All Apex classes are
 * required to have at least 75% code coverage in order to be deployed
 * to a production org. In addition, all triggers must have some code coverage.
 * 
 * The @isTest class annotation indicates this class only contains test
 * methods. Classes defined with the @isTest annotation do not count against
 * the org size limit for all Apex scripts.
 *
 * See the Apex Language Reference for more information about Testing and Code Coverage.
 */
@IsTest
private class CaseSlaEvaluatorTest {

    private static Id getBusinessHoursId() {
        return [
            SELECT Id
            FROM BusinessHours
            WHERE IsDefault = true
            LIMIT 1
        ].Id;
    }

    private static Case createCase(
        String priority,
        Datetime lastModifiedDate
    ) {
        Case c = new Case(
            Subject = 'SLA Test Case',
            Status = 'New',
            Origin = 'Phone',
            Priority = priority
        );

        insert c;

        Test.setCreatedDate(c.Id, lastModifiedDate);

        return [
            SELECT Id, Priority, LastModifiedDate
            FROM Case
            WHERE Id = :c.Id
        ];
    }

    @IsTest
    static void testHighPriorityOnTrack() {

        Id businessHoursId = getBusinessHoursId();

        Datetime start = Datetime.newInstance(
            2026, 8, 10, 9, 0, 0
        );

        Datetime now = Datetime.newInstance(
            2026, 8, 10, 10, 0, 0
        );

        Datetime target = Datetime.newInstance(
            2026, 8, 10, 13, 0, 0
        );

        Case c = createCase(
            'High',
            Datetime.newInstance(2026, 8, 10, 9, 50, 0)
        );

        CaseSlaEvaluator.MilestoneData milestone =
            new CaseSlaEvaluator.MilestoneData(
                start,
                target,
                false
            );

        CaseSlaEvaluator.Result result =
            CaseSlaEvaluator.evaluate(
                c,
                milestone,
                businessHoursId,
                now
            );

        Assert.areEqual(
            CaseSlaEvaluator.SlaStatus.ON_TRACK,
            result.status
        );

        Assert.isFalse(result.shouldEscalate);
    }

    @IsTest
    static void testHighPriorityAtRiskAndEscalated() {

        Id businessHoursId = getBusinessHoursId();

        Datetime start = Datetime.newInstance(
            2026, 8, 10, 9, 0, 0
        );

        Datetime now = Datetime.newInstance(
            2026, 8, 10, 11, 0, 0
        );

        Datetime target = Datetime.newInstance(
            2026, 8, 10, 13, 0, 0
        );

        Case c = createCase(
            'High',
            Datetime.newInstance(2026, 8, 10, 9, 30, 0)
        );

        CaseSlaEvaluator.MilestoneData milestone =
            new CaseSlaEvaluator.MilestoneData(
                start,
                target,
                false
            );

        CaseSlaEvaluator.Result result =
            CaseSlaEvaluator.evaluate(
                c,
                milestone,
                businessHoursId,
                now
            );

        Assert.areEqual(
            CaseSlaEvaluator.SlaStatus.AT_RISK,
            result.status
        );

        Assert.isTrue(result.shouldEscalate);
    }

    @IsTest
    static void testBreached() {

        Id businessHoursId = getBusinessHoursId();

        Datetime start = Datetime.newInstance(
            2026, 8, 10, 9, 0, 0
        );

        Datetime target = Datetime.newInstance(
            2026, 8, 10, 10, 0, 0
        );

        Datetime now = Datetime.newInstance(
            2026, 8, 10, 11, 0, 0
        );

        Case c = createCase(
            'Medium',
            Datetime.newInstance(2026, 8, 10, 9, 0, 0)
        );

        CaseSlaEvaluator.MilestoneData milestone =
            new CaseSlaEvaluator.MilestoneData(
                start,
                target,
                false
            );

        CaseSlaEvaluator.Result result =
            CaseSlaEvaluator.evaluate(
                c,
                milestone,
                businessHoursId,
                now
            );

        Assert.areEqual(
            CaseSlaEvaluator.SlaStatus.BREACHED,
            result.status
        );

        Assert.isTrue(result.shouldEscalate);
    }

        @IsTest
    static void testExactlyAtTarget() {
        Id businessHoursId = getBusinessHoursId();

        Datetime start = Datetime.newInstance(
            2026, 8, 10, 9, 0, 0
        );

        Datetime target = Datetime.newInstance(
            2026, 8, 10, 12, 0, 0
        );

        Case c = createCase(
            'Medium',
            Datetime.newInstance(2026, 8, 10, 11, 0, 0)
        );

        CaseSlaEvaluator.MilestoneData milestone =
            new CaseSlaEvaluator.MilestoneData(
                start,
                target,
                false
            );

        CaseSlaEvaluator.Result result =
            CaseSlaEvaluator.evaluate(
                c,
                milestone,
                businessHoursId,
                target
            );

        Assert.areEqual(
            CaseSlaEvaluator.SlaStatus.BREACHED,
            result.status
        );

        Assert.isTrue(result.shouldEscalate);

        Assert.areEqual(
            0,
            result.remainingBusinessMinutes
        );
    }

    @IsTest
    static void testOneMinuteBeforeTarget() {

        Id businessHoursId = getBusinessHoursId();

        Datetime start = Datetime.newInstance(
            2026, 8, 10, 9, 0, 0
        );

        Datetime target = Datetime.newInstance(
            2026, 8, 10, 10, 0, 0
        );

        Datetime now = target.addMinutes(-1);

        Case c = createCase(
            'High',
            Datetime.newInstance(2026, 8, 10, 9, 50, 0)
        );

        CaseSlaEvaluator.MilestoneData milestone =
            new CaseSlaEvaluator.MilestoneData(
                start,
                target,
                false
            );

        CaseSlaEvaluator.Result result =
            CaseSlaEvaluator.evaluate(
                c,
                milestone,
                businessHoursId,
                now
            );

        Assert.areEqual(
            CaseSlaEvaluator.SlaStatus.AT_RISK,
            result.status
        );

        Assert.isTrue(result.shouldEscalate);
    }

    @IsTest
    static void testOneMinuteAfterTarget() {

        Id businessHoursId = getBusinessHoursId();

        Datetime start = Datetime.newInstance(
            2026, 8, 10, 9, 0, 0
        );

        Datetime target = Datetime.newInstance(
            2026, 8, 10, 10, 0, 0
        );

        Datetime now = target.addMinutes(1);

        Case c = createCase(
            'Low',
            Datetime.newInstance(2026, 8, 10, 9, 0, 0)
        );

        CaseSlaEvaluator.MilestoneData milestone =
            new CaseSlaEvaluator.MilestoneData(
                start,
                target,
                false
            );

        CaseSlaEvaluator.Result result =
            CaseSlaEvaluator.evaluate(
                c,
                milestone,
                businessHoursId,
                now
            );

        Assert.areEqual(
            CaseSlaEvaluator.SlaStatus.BREACHED,
            result.status
        );

        Assert.isTrue(result.shouldEscalate);
    }

    @IsTest
    static void testViolatedMilestone() {

        Id businessHoursId = getBusinessHoursId();

        Datetime start = Datetime.newInstance(
            2026, 8, 10, 9, 0, 0
        );

        Datetime target = Datetime.newInstance(
            2026, 8, 10, 13, 0, 0
        );

        Datetime now = Datetime.newInstance(
            2026, 8, 10, 10, 0, 0
        );

        Case c = createCase(
            'Low',
            Datetime.newInstance(2026, 8, 10, 9, 30, 0)
        );

        CaseSlaEvaluator.MilestoneData milestone =
            new CaseSlaEvaluator.MilestoneData(
                start,
                target,
                true
            );

        CaseSlaEvaluator.Result result =
            CaseSlaEvaluator.evaluate(
                c,
                milestone,
                businessHoursId,
                now
            );

        Assert.areEqual(
            CaseSlaEvaluator.SlaStatus.BREACHED,
            result.status
        );

        Assert.isTrue(result.shouldEscalate);
    }
}