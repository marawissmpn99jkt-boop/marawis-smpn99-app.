create or replace function public.submit_marawis_live_answer(p_session_id uuid,p_question_id bigint,p_selected_index integer)
returns table(points_awarded integer,total_score integer,correct boolean)
language plpgsql security definer set search_path=public as $$
declare
 v_user uuid:=auth.uid();
 v_session public.marawis_live_quiz_sessions%rowtype;
 v_correct integer;
 v_expected_question_id bigint;
 v_ms integer;
 v_points integer:=0;
 v_is_correct boolean;
 v_total_score integer;
begin
 if v_user is null then raise exception 'Login diperlukan'; end if;
 select * into v_session from public.marawis_live_quiz_sessions where id=p_session_id and status='question';
 if not found then raise exception 'Pertanyaan tidak sedang dibuka'; end if;
 if not exists(select 1 from public.marawis_live_quiz_players where session_id=p_session_id and user_id=v_user) then raise exception 'Kamu belum bergabung ke permainan'; end if;
 if v_session.question_started_at is null or now() > v_session.question_started_at + make_interval(secs => v_session.question_duration_seconds) then
   raise exception 'Waktu menjawab sudah habis';
 end if;
 select id into v_expected_question_id from public.marawis_quiz_questions
 where quiz_id=v_session.quiz_id and question_type='mcq'
 order by sort_order,id offset v_session.current_question_index limit 1;
 if v_expected_question_id is null or v_expected_question_id<>p_question_id then raise exception 'Soal tidak cocok dengan sesi aktif'; end if;
 select correct_index into v_correct from public.marawis_quiz_answers where question_id=p_question_id;
 if v_correct is null then raise exception 'Kunci jawaban tidak tersedia'; end if;
 v_is_correct:=p_selected_index=v_correct;
 v_ms:=greatest(0,least(v_session.question_duration_seconds*1000,round(extract(epoch from(now()-v_session.question_started_at))*1000)::integer));
 if v_is_correct then v_points:=greatest(100,1000-round(500.0*v_ms/(v_session.question_duration_seconds*1000))::integer); end if;
 insert into public.marawis_live_quiz_responses(session_id,question_id,user_id,selected_index,points_awarded,response_ms)
 values(p_session_id,p_question_id,v_user,p_selected_index,v_points,v_ms) on conflict(session_id,question_id,user_id) do nothing;
 if not found then raise exception 'Jawaban sudah dikirim'; end if;
 update public.marawis_live_quiz_players set score=score+v_points
 where session_id=p_session_id and user_id=v_user returning score into v_total_score;
 return query select v_points,v_total_score,v_is_correct;
end;
$$;
revoke all on function public.submit_marawis_live_answer(uuid,bigint,integer) from public,anon;
grant execute on function public.submit_marawis_live_answer(uuid,bigint,integer) to authenticated;