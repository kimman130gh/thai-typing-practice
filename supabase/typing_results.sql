-- ============================================================================
-- Thai Typing Practice & MS Word Exam Results Table (โรงเรียนแม่ต๋ำตาดควันวิทยาคม)
-- เก็บเฉพาะผลการสอบ 2 ชุด (Quiz 1 ปรนัย 10 ข้อ และ Quiz 2 สอบพิมพ์จับเวลา 60 วิ)
-- ส่วนการฝึกพิมพ์ 6 ด่านเก็บเฉพาะใน localStorage ของเครื่องนักเรียน
-- วิธีติดตั้ง: นำไฟล์นี้ไปวางใน Supabase SQL Editor แล้วกด Run 1 ครั้ง
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.typing_test_results (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_code text NOT NULL CHECK (char_length(trim(student_code)) BETWEEN 1 AND 20),
  student_name text NOT NULL CHECK (char_length(trim(student_name)) BETWEEN 2 AND 120),
  student_grade text NOT NULL CHECK (char_length(trim(student_grade)) BETWEEN 1 AND 20),
  student_room text NOT NULL CHECK (char_length(trim(student_room)) BETWEEN 1 AND 20),
  test_type text NOT NULL CHECK (test_type IN ('quiz1_mcq', 'quiz2_timed')),
  score integer CHECK (score IS NULL OR (score >= 0 AND score <= 10)),
  max_score integer CHECK (max_score IS NULL OR (max_score >= 1 AND max_score <= 10)),
  wpm integer CHECK (wpm IS NULL OR (wpm >= 0 AND wpm <= 250)),
  accuracy integer CHECK (accuracy IS NULL OR (accuracy >= 0 AND accuracy <= 100)),
  correct_chars integer CHECK (correct_chars IS NULL OR (correct_chars >= 0 AND correct_chars <= 5000)),
  grade_label text CHECK (grade_label IS NULL OR char_length(grade_label) <= 60),
  submitted_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_typing_results_submitted
  ON public.typing_test_results (submitted_at DESC);

CREATE INDEX IF NOT EXISTS idx_typing_results_room_type
  ON public.typing_test_results (student_grade, student_room, test_type);

CREATE INDEX IF NOT EXISTS idx_typing_results_code
  ON public.typing_test_results (student_code);

ALTER TABLE public.typing_test_results ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.typing_test_results FROM PUBLIC, anon, authenticated;
GRANT INSERT ON TABLE public.typing_test_results TO anon, authenticated;
GRANT SELECT, DELETE ON TABLE public.typing_test_results TO authenticated;

DROP POLICY IF EXISTS typing_results_student_insert ON public.typing_test_results;
CREATE POLICY typing_results_student_insert
  ON public.typing_test_results
  FOR INSERT
  TO anon, authenticated
  WITH CHECK (
    char_length(trim(student_code)) BETWEEN 1 AND 20
    AND char_length(trim(student_name)) BETWEEN 2 AND 120
    AND char_length(trim(student_grade)) BETWEEN 1 AND 20
    AND char_length(trim(student_room)) BETWEEN 1 AND 20
    AND (
      (test_type = 'quiz1_mcq' AND score IS NOT NULL AND max_score = 10 AND score BETWEEN 0 AND 10)
      OR
      (test_type = 'quiz2_timed' AND wpm IS NOT NULL AND accuracy IS NOT NULL AND wpm BETWEEN 0 AND 250 AND accuracy BETWEEN 0 AND 100)
    )
  );

DROP POLICY IF EXISTS typing_results_teacher_select ON public.typing_test_results;
CREATE POLICY typing_results_teacher_select
  ON public.typing_test_results
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.teacher_admins ta
      WHERE ta.user_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS typing_results_teacher_delete ON public.typing_test_results;
CREATE POLICY typing_results_teacher_delete
  ON public.typing_test_results
  FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.teacher_admins ta
      WHERE ta.user_id = (SELECT auth.uid())
    )
  );

-- Reload PostgREST schema cache
NOTIFY pgrst, 'reload schema';
