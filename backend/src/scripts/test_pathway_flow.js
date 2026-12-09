const assert = require('assert');
const { connectDB, disconnectDB, getPool } = require('../database/connection');
const pathwayService = require('../modules/pathway/pathway.service');

const TOPIC_ID = 'a84e88ab-7d39-4ddd-9f6f-105e03991302';
const STUDENT_ID = 'a957ec0e-231c-47a1-a7f5-7aed8d4ce63b';

async function run() {
  await connectDB();
  const pool = getPool();

  // Reset test user's pathway progress before test
  await pool.query('DELETE FROM student_pathway_stage_progress WHERE user_id = $1', [STUDENT_ID]);
  await pool.query('DELETE FROM student_pathway_lesson_progress WHERE user_id = $1', [STUDENT_ID]);

  try {
    // 1. Test Speaking Tier Evaluation (6 words: 4 matched -> almost/pass; 6 -> clear; 2 -> practice)
    const t1 = pathwayService.evaluateSpeakingTier(
      'The Dragon Bridge crosses Han River',
      'dragon bridge crosses river'
    );
    assert.strictEqual(t1.matchedCount, 4);
    assert.strictEqual(t1.totalWords, 6);
    assert.strictEqual(t1.tier, 'almost');
    assert.strictEqual(t1.tierLabel, 'Gần đúng');
    assert.strictEqual(t1.passed, true);

    const t2 = pathwayService.evaluateSpeakingTier(
      'The Dragon Bridge crosses Han River',
      'The Dragon Bridge crosses Han River'
    );
    assert.strictEqual(t2.tier, 'clear');
    assert.strictEqual(t2.tierLabel, 'Rõ');
    assert.strictEqual(t2.passed, true);

    const t3 = pathwayService.evaluateSpeakingTier(
      'The Dragon Bridge crosses Han River',
      'hello bridge'
    );
    assert.strictEqual(t3.tier, 'practice');
    assert.strictEqual(t3.tierLabel, 'Cần luyện');
    assert.strictEqual(t3.passed, false);
    console.log('✓ 1. Speaking tier grading (Rõ / Gần đúng / Cần luyện, 4/6 pass) verified');

    // 2. Test Topic Pathway initial state
    const pathway1 = await pathwayService.getTopicPathway(STUDENT_ID, TOPIC_ID);
    assert.strictEqual(pathway1.lessons.length, 3);
    assert.strictEqual(pathway1.lessons[0].isUnlocked, true);
    assert.strictEqual(pathway1.lessons[1].isUnlocked, false);
    assert.strictEqual(pathway1.lessons[2].isUnlocked, false);
    assert.strictEqual(pathway1.lessons[0].stages.length, 3);
    console.log('✓ 2. Topic pathway ordered lessons & 3 stages verified');

    const lesson1 = pathway1.lessons[0];
    const lesson2 = pathway1.lessons[1];
    const stage1Id = lesson1.stages[0].id;

    // 3. Challenge exam blocked on locked lesson 2
    let lockedBlocked = false;
    try {
      await pathwayService.getChallengeExam(STUDENT_ID, lesson2.id);
    } catch (e) {
      if (e.code === 'CHALLENGE_LOCKED') lockedBlocked = true;
    }
    assert.strictEqual(lockedBlocked, true);
    console.log('✓ 3. Challenge exam blocked on locked lesson (no skipping)');

    // 4. Challenge exam on unlocked Lesson 1 returns 3 listening + 2 speaking = 5 questions
    const challenge = await pathwayService.getChallengeExam(STUDENT_ID, lesson1.id);
    assert.strictEqual(challenge.listeningQuestions.length, 3);
    assert.strictEqual(challenge.speakingQuestions.length, 2);
    assert.strictEqual(challenge.totalQuestions, 5);
    console.log('✓ 4. Challenge exam picks 5 random questions (3 listening + 2 speaking)');

    // 5. Stage Listening fail (75% <= 80%) + Remediation flow
    const listenFail = await pathwayService.submitStageListening(STUDENT_ID, stage1Id, {
      'b1-s1-l1': 0,
      'b1-s1-l2': 1,
      'b1-s1-l3': 0,
      'b1-s1-l4': 0, // wrong (correct is 1)
    });
    assert.strictEqual(listenFail.percent, 75);
    assert.strictEqual(listenFail.passed, false);
    assert.strictEqual(listenFail.wrongItems.length, 1);

    const rem = await pathwayService.getStageRemediation(STUDENT_ID, stage1Id);
    assert.strictEqual(rem.hasErrors, true);
    assert.strictEqual(rem.listeningItems.length, 1);
    assert.strictEqual(rem.listeningItems[0].id, 'b1-s1-l4');

    const remSubmit = await pathwayService.submitStageRemediation(STUDENT_ID, stage1Id, {
      listeningAnswers: { 'b1-s1-l4': 1 },
    });
    assert.strictEqual(remSubmit.fixedListeningCount, 1);
    assert.strictEqual(remSubmit.remainingListeningCount, 0);
    console.log('✓ 5. Listening >80% threshold & 3-5 min error remediation verified');

    // 6. Temporary unlock after >3 failed attempts (1 fail from above + 3 speaking fails = 4 fails)
    for (let i = 0; i < 3; i++) {
      const spFail = await pathwayService.submitStageSpeaking(STUDENT_ID, stage1Id, [
        { id: 'b1-s1-s1', spokenText: 'hello' },
        { id: 'b1-s1-s2', spokenText: 'bridge' },
      ]);
      assert.strictEqual(spFail.passed, false);
      if (i === 2) {
        assert.strictEqual(spFail.failMeta.failedAttempts, 4);
        assert.strictEqual(spFail.failMeta.tempUnlockedNext, true);
      }
    }

    const pathwayAfterTemp = await pathwayService.getTopicPathway(STUDENT_ID, TOPIC_ID);
    assert.strictEqual(pathwayAfterTemp.lessons[0].needsReview, true);
    assert.strictEqual(pathwayAfterTemp.lessons[1].isUnlocked, true);
    assert.strictEqual(pathwayAfterTemp.lessons[1].tempUnlocked, true);

    const reviewList = await pathwayService.getReviewList(STUDENT_ID);
    assert.strictEqual(reviewList.length, 1);
    assert.strictEqual(reviewList[0].lessonId, lesson1.id);
    console.log('✓ 6. Temporary unlock after >3 failed attempts & Review List verified');

    // 7. Pass Challenge Exam on Lesson 1 -> marks passed & clears needsReview
    const challengeDetail = await pathwayService.getChallengeExam(STUDENT_ID, lesson1.id);
    const lAns = {};
    for (const q of challengeDetail.listeningQuestions) {
      // look up correctIndex from DB bank
      const bankRes = await pool.query('SELECT question_bank_json FROM pathway_lessons WHERE id = $1', [lesson1.id]);
      const bankQ = bankRes.rows[0].question_bank_json.find((x) => x.id === q.id);
      lAns[q.id] = bankQ.correctIndex;
    }
    const sItems = challengeDetail.speakingQuestions.map((q) => ({
      id: q.id,
      spokenText: q.text,
    }));
    const chalSubmit = await pathwayService.submitChallengeExam(STUDENT_ID, lesson1.id, {
      listeningAnswers: lAns,
      speakingItems: sItems,
    });
    assert.strictEqual(chalSubmit.passed, true);

    const pathwayAfterPass = await pathwayService.getTopicPathway(STUDENT_ID, TOPIC_ID);
    assert.strictEqual(pathwayAfterPass.lessons[0].isPassed, true);
    assert.strictEqual(pathwayAfterPass.lessons[0].needsReview, false);
    assert.strictEqual(pathwayAfterPass.lessons[0].canChallenge, false);
    console.log('✓ 7. Challenge exam pass marks lesson completed & clears review flag');

    console.log('\nALL PATHWAY BACKEND TESTS PASSED!');
  } finally {
    // Clean up test data
    await pool.query('DELETE FROM student_pathway_stage_progress WHERE user_id = $1', [STUDENT_ID]);
    await pool.query('DELETE FROM student_pathway_lesson_progress WHERE user_id = $1', [STUDENT_ID]);
    await disconnectDB();
  }
}

run().catch((err) => {
  console.error('TEST FAILED:', err);
  process.exit(1);
});
