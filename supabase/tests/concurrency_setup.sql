-- Disposable test project only. Commits one synthetic user for separate sessions.
insert into auth.users(id,email,raw_user_meta_data) values
 ('30000000-0000-4000-8000-000000000001','outflow-concurrency@example.invalid','{}');
