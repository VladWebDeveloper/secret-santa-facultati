create table public.santa_password_requests (
 user_id uuid primary key references public.participants(user_id) on delete cascade,
 requested_at timestamptz not null default now(),
 last_generated_at timestamptz,
 sent_at timestamptz
);
alter table public.santa_password_requests enable row level security;
revoke all on public.santa_password_requests from public, anon, authenticated;
grant select,insert,update,delete on public.santa_password_requests to service_role;
create or replace function public.request_santa_password_reset(p_email text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
 if p_email is null or length(p_email)>254 then return; end if;
 insert into public.santa_password_requests(user_id)
 select p.user_id from public.participants p
 where lower(p.email)=lower(btrim(p_email))
 on conflict(user_id) do update set requested_at=now(),sent_at=null
 where public.santa_password_requests.requested_at < now()-interval '10 minutes';
end;
$$;
revoke all on function public.request_santa_password_reset(text) from public;
grant execute on function public.request_santa_password_reset(text) to anon,authenticated;