-- =====================================================================
-- TecniCita · esquema de base de datos para Supabase (PostgreSQL)
-- Pégalo completo en: Supabase → SQL Editor → New query → Run.
-- Es idempotente: puedes ejecutarlo otra vez sin romper nada.
-- =====================================================================

create extension if not exists btree_gist;

-- ---------------------------------------------------------------------
-- 1. Tablas
-- ---------------------------------------------------------------------

create table if not exists public.perfiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  nombre     text not null,
  rol        text not null check (rol in ('cliente', 'tecnico')),
  telefono   text,
  creado_en  timestamptz not null default now()
);

create table if not exists public.tecnicos (
  id            uuid primary key references public.perfiles (id) on delete cascade,
  nombre        text not null,
  telefono      text not null default '',
  servicio      text not null check (servicio in ('electricidad', 'gasfiteria', 'computo')),
  descripcion   text not null default '',
  latitud       double precision not null default -5.1945,
  longitud      double precision not null default -80.6328,
  calificacion  numeric(3, 2) not null default 0,
  resenas       integer not null default 0,
  trabajos      integer not null default 0,
  creado_en     timestamptz not null default now()
);

create table if not exists public.citas (
  id             uuid primary key,
  cliente_id     uuid not null references public.perfiles (id) on delete cascade,
  cliente_nombre text not null,
  tecnico_id     uuid not null references public.tecnicos (id) on delete cascade,
  servicio       text not null check (servicio in ('electricidad', 'gasfiteria', 'computo')),
  descripcion    text not null,
  fecha_hora     timestamptz not null,
  fin            timestamptz not null,
  estado         text not null default 'pendiente'
                 check (estado in ('pendiente', 'confirmada', 'completada', 'cancelada')),
  foto_url       text,
  latitud        double precision not null,
  longitud       double precision not null,
  direccion      text not null,
  creado_en      timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  -- Un técnico no puede tener dos citas activas que se pisen (1 hora cada una).
  constraint citas_sin_cruce exclude using gist (
    tecnico_id with =,
    tstzrange(fecha_hora, fin) with &&
  ) where (estado in ('pendiente', 'confirmada'))
);

create index if not exists idx_citas_cliente on public.citas (cliente_id);
create index if not exists idx_citas_tecnico on public.citas (tecnico_id);

create table if not exists public.resenas (
  cita_id     uuid primary key references public.citas (id) on delete cascade,
  cliente_id  uuid not null references public.perfiles (id) on delete cascade,
  tecnico_id  uuid not null references public.tecnicos (id) on delete cascade,
  puntaje     smallint not null check (puntaje between 1 and 5),
  comentario  text not null default '',
  creado_en   timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- 2. Alta automática de perfil al registrarse (Supabase Auth)
--    La app manda nombre, rol, servicio y teléfono en los metadatos.
-- ---------------------------------------------------------------------

create or replace function public.crear_perfil_nuevo_usuario()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rol      text := coalesce(new.raw_user_meta_data ->> 'rol', 'cliente');
  v_nombre   text := coalesce(nullif(trim(new.raw_user_meta_data ->> 'nombre'), ''), split_part(new.email, '@', 1));
  v_telefono text := coalesce(new.raw_user_meta_data ->> 'telefono', '');
begin
  if v_rol not in ('cliente', 'tecnico') then
    v_rol := 'cliente';
  end if;

  insert into public.perfiles (id, nombre, rol, telefono)
  values (new.id, v_nombre, v_rol, nullif(v_telefono, ''))
  on conflict (id) do nothing;

  if v_rol = 'tecnico' then
    insert into public.tecnicos (id, nombre, telefono, servicio, descripcion, latitud, longitud)
    values (
      new.id,
      v_nombre,
      v_telefono,
      coalesce(new.raw_user_meta_data ->> 'servicio', 'electricidad'),
      coalesce(new.raw_user_meta_data ->> 'descripcion', ''),
      coalesce((new.raw_user_meta_data ->> 'latitud')::double precision, -5.1945),
      coalesce((new.raw_user_meta_data ->> 'longitud')::double precision, -80.6328)
    )
    on conflict (id) do nothing;
  end if;
  return new;
end;
$$;

drop trigger if exists al_crear_usuario on auth.users;
create trigger al_crear_usuario
  after insert on auth.users
  for each row execute function public.crear_perfil_nuevo_usuario();

-- ---------------------------------------------------------------------
-- 3. Reglas de negocio de las citas (se validan en el servidor)
-- ---------------------------------------------------------------------

create or replace function public.citas_preparar()
returns trigger
language plpgsql
as $$
begin
  new.fin := new.fecha_hora + interval '1 hour';
  new.actualizado_en := now();

  if tg_op = 'UPDATE' and auth.uid() is not null then
    if auth.uid() = old.cliente_id then
      -- El cliente edita solo mientras está pendiente, o cancela.
      if new.estado is distinct from old.estado then
        if not (new.estado = 'cancelada' and old.estado in ('pendiente', 'confirmada')) then
          raise exception 'El cliente solo puede cancelar una cita activa' using errcode = 'P0001';
        end if;
      elsif old.estado <> 'pendiente' then
        raise exception 'Solo se puede editar una cita pendiente' using errcode = 'P0001';
      end if;
    elsif auth.uid() = old.tecnico_id then
      -- El técnico solo cambia el estado.
      if (new.cliente_id, new.tecnico_id, new.cliente_nombre, new.servicio, new.descripcion,
          new.fecha_hora, new.foto_url, new.latitud, new.longitud, new.direccion)
         is distinct from
         (old.cliente_id, old.tecnico_id, old.cliente_nombre, old.servicio, old.descripcion,
          old.fecha_hora, old.foto_url, old.latitud, old.longitud, old.direccion) then
        raise exception 'El técnico solo puede cambiar el estado' using errcode = 'P0001';
      end if;
      if not (
        (old.estado = 'pendiente'  and new.estado in ('pendiente', 'confirmada', 'cancelada')) or
        (old.estado = 'confirmada' and new.estado in ('confirmada', 'completada', 'cancelada')) or
        (old.estado = new.estado)
      ) then
        raise exception 'Cambio de estado no permitido (% a %)', old.estado, new.estado using errcode = 'P0001';
      end if;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists antes_de_guardar_cita on public.citas;
create trigger antes_de_guardar_cita
  before insert or update on public.citas
  for each row execute function public.citas_preparar();

-- Suma un trabajo al técnico cuando la cita pasa a "completada".
create or replace function public.citas_contar_trabajo()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.estado = 'completada' and old.estado is distinct from 'completada' then
    update public.tecnicos set trabajos = trabajos + 1 where id = new.tecnico_id;
  end if;
  return new;
end;
$$;

drop trigger if exists despues_de_completar_cita on public.citas;
create trigger despues_de_completar_cita
  after update on public.citas
  for each row execute function public.citas_contar_trabajo();

-- Recalcula el promedio de calificación al llegar una reseña.
create or replace function public.resenas_recalcular()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.tecnicos
     set calificacion = round((calificacion * resenas + new.puntaje) / (resenas + 1), 2),
         resenas = resenas + 1
   where id = new.tecnico_id;
  return new;
end;
$$;

drop trigger if exists despues_de_resena on public.resenas;
create trigger despues_de_resena
  after insert on public.resenas
  for each row execute function public.resenas_recalcular();

-- ---------------------------------------------------------------------
-- 4. Seguridad por filas (RLS)
-- ---------------------------------------------------------------------

alter table public.perfiles enable row level security;
alter table public.tecnicos enable row level security;
alter table public.citas    enable row level security;
alter table public.resenas  enable row level security;

drop policy if exists perfiles_ver_propio on public.perfiles;
create policy perfiles_ver_propio on public.perfiles
  for select to authenticated using (id = auth.uid());

drop policy if exists perfiles_editar_propio on public.perfiles;
create policy perfiles_editar_propio on public.perfiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists tecnicos_ver_todos on public.tecnicos;
create policy tecnicos_ver_todos on public.tecnicos
  for select to authenticated using (true);

drop policy if exists tecnicos_editar_propio on public.tecnicos;
create policy tecnicos_editar_propio on public.tecnicos
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- El técnico solo puede tocar estas columnas (no su calificación ni sus trabajos).
revoke update on public.tecnicos from authenticated;
grant update (nombre, telefono, descripcion, latitud, longitud) on public.tecnicos to authenticated;

drop policy if exists citas_ver_propias on public.citas;
create policy citas_ver_propias on public.citas
  for select to authenticated
  using (auth.uid() = cliente_id or auth.uid() = tecnico_id);

drop policy if exists citas_crear_cliente on public.citas;
create policy citas_crear_cliente on public.citas
  for insert to authenticated
  with check (auth.uid() = cliente_id and estado = 'pendiente');

drop policy if exists citas_actualizar_partes on public.citas;
create policy citas_actualizar_partes on public.citas
  for update to authenticated
  using (auth.uid() = cliente_id or auth.uid() = tecnico_id)
  with check (auth.uid() = cliente_id or auth.uid() = tecnico_id);

drop policy if exists citas_borrar_cliente on public.citas;
create policy citas_borrar_cliente on public.citas
  for delete to authenticated using (auth.uid() = cliente_id);

drop policy if exists resenas_ver on public.resenas;
create policy resenas_ver on public.resenas
  for select to authenticated using (true);

drop policy if exists resenas_crear on public.resenas;
create policy resenas_crear on public.resenas
  for insert to authenticated
  with check (
    auth.uid() = cliente_id
    and exists (
      select 1 from public.citas c
       where c.id = cita_id
         and c.cliente_id = auth.uid()
         and c.tecnico_id = resenas.tecnico_id
         and c.estado = 'completada'
    )
  );

-- ---------------------------------------------------------------------
-- 5. Realtime: las citas y los técnicos se propagan a todos los dispositivos
-- ---------------------------------------------------------------------

do $$
begin
  begin
    alter publication supabase_realtime add table public.citas;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.tecnicos;
  exception when duplicate_object then null;
  end;
end $$;

alter table public.citas replica identity full;

-- ---------------------------------------------------------------------
-- 6. Storage: fotos de los desperfectos (una carpeta por cliente)
-- ---------------------------------------------------------------------

insert into storage.buckets (id, name, public)
values ('fotos-citas', 'fotos-citas', true)
on conflict (id) do nothing;

drop policy if exists fotos_citas_subir on storage.objects;
create policy fotos_citas_subir on storage.objects
  for insert to authenticated
  with check (bucket_id = 'fotos-citas' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists fotos_citas_reemplazar on storage.objects;
create policy fotos_citas_reemplazar on storage.objects
  for update to authenticated
  using (bucket_id = 'fotos-citas' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists fotos_citas_borrar on storage.objects;
create policy fotos_citas_borrar on storage.objects
  for delete to authenticated
  using (bucket_id = 'fotos-citas' and (storage.foldername(name))[1] = auth.uid()::text);
