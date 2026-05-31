/*
  # BigTodo Schema

  ## Summary
  Creates the core tables for the BigTodo iOS app which captures tasks from
  continuous background audio recordings and speech transcription.

  ## New Tables

  ### audio_sessions
  - id (uuid, primary key) - matches the iOS SwiftData local UUID
  - started_at (timestamptz) - when the recording session began
  - ended_at (timestamptz, nullable) - when the session ended
  - file_url (text) - local file path reference on the device
  - duration_seconds (float8) - total recording duration
  - is_processed (bool) - whether speech recognition has run on this session
  - user_id (uuid) - owner reference for RLS
  - created_at (timestamptz) - server-side creation timestamp

  ### transcriptions
  - id (uuid, primary key) - matches iOS local UUID
  - text (text) - full transcribed text from speech recognition
  - confidence (float8) - average confidence score from speech recognizer
  - timestamp_start (float8) - start offset in seconds within audio session
  - timestamp_end (float8) - end offset in seconds
  - created_at (timestamptz)
  - extracted_todo_count (int) - number of todos extracted from this transcription
  - audio_session_id (uuid, FK -> audio_sessions) - parent recording session
  - user_id (uuid) - owner reference for RLS

  ### todos
  - id (uuid, primary key) - matches iOS local UUID
  - title (text) - the task title extracted or manually entered
  - notes (text) - additional notes
  - is_completed (bool) - completion status
  - priority (text) - low / medium / high
  - created_at (timestamptz)
  - completed_at (timestamptz, nullable)
  - due_date (timestamptz, nullable)
  - source_transcription_id (uuid, nullable FK -> transcriptions)
  - user_id (uuid) - owner reference for RLS

  ## Security
  - RLS enabled on all three tables
  - Users can only access their own rows via auth.uid() = user_id
*/

CREATE TABLE IF NOT EXISTS audio_sessions (
  id uuid PRIMARY KEY,
  started_at timestamptz NOT NULL,
  ended_at timestamptz,
  file_url text NOT NULL DEFAULT '',
  duration_seconds float8 NOT NULL DEFAULT 0,
  is_processed boolean NOT NULL DEFAULT false,
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS transcriptions (
  id uuid PRIMARY KEY,
  text text NOT NULL DEFAULT '',
  confidence float8 NOT NULL DEFAULT 1.0,
  timestamp_start float8 NOT NULL DEFAULT 0,
  timestamp_end float8 NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  extracted_todo_count integer NOT NULL DEFAULT 0,
  audio_session_id uuid REFERENCES audio_sessions(id) ON DELETE SET NULL,
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS todos (
  id uuid PRIMARY KEY,
  title text NOT NULL DEFAULT '',
  notes text NOT NULL DEFAULT '',
  is_completed boolean NOT NULL DEFAULT false,
  priority text NOT NULL DEFAULT 'medium',
  created_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz,
  due_date timestamptz,
  source_transcription_id uuid REFERENCES transcriptions(id) ON DELETE SET NULL,
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_audio_sessions_user_id ON audio_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_audio_sessions_started_at ON audio_sessions(started_at DESC);
CREATE INDEX IF NOT EXISTS idx_transcriptions_user_id ON transcriptions(user_id);
CREATE INDEX IF NOT EXISTS idx_transcriptions_audio_session_id ON transcriptions(audio_session_id);
CREATE INDEX IF NOT EXISTS idx_todos_user_id ON todos(user_id);
CREATE INDEX IF NOT EXISTS idx_todos_created_at ON todos(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_todos_is_completed ON todos(is_completed);
CREATE INDEX IF NOT EXISTS idx_todos_priority ON todos(priority);

ALTER TABLE audio_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE transcriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE todos ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own audio sessions"
  ON audio_sessions FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own audio sessions"
  ON audio_sessions FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own audio sessions"
  ON audio_sessions FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own audio sessions"
  ON audio_sessions FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can view own transcriptions"
  ON transcriptions FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own transcriptions"
  ON transcriptions FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own transcriptions"
  ON transcriptions FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own transcriptions"
  ON transcriptions FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can view own todos"
  ON todos FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own todos"
  ON todos FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own todos"
  ON todos FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own todos"
  ON todos FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);
