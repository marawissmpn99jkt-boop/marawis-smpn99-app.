-- Multiplayer Obby Arena support.
alter table public.multiplayer_rooms
  drop constraint if exists multiplayer_rooms_game_type_check;

alter table public.multiplayer_rooms
  add constraint multiplayer_rooms_game_type_check
  check (game_type in (
    'quiz_arena',
    'who_leader',
    'draw_guess',
    'reaction_rush',
    'this_or_that',
    'word_guess',
    'word_scramble',
    'emoji_guess',
    'marawis_chess',
    'obby_arena'
  ));

alter table public.multiplayer_players
  add column if not exists obby_progress double precision not null default 0
    check (obby_progress >= 0 and obby_progress <= 1),
  add column if not exists obby_lane smallint not null default 1
    check (obby_lane between 0 and 2),
  add column if not exists obby_checkpoint double precision not null default 0
    check (obby_checkpoint >= 0 and obby_checkpoint <= 1),
  add column if not exists obby_finished_at timestamptz;

create index if not exists multiplayer_players_obby_progress_idx
  on public.multiplayer_players (room_id, obby_progress desc);
