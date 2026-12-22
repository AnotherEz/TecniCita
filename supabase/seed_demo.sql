-- =====================================================================
-- TecniCita · técnicos de demostración (OPCIONAL)
-- Ejecutar DESPUÉS de schema.sql. Crea 7 técnicos que ya pueden iniciar
-- sesión con la contraseña  Tecnicita2026
-- Correos: carlos@tecnicita.pe, luis@..., marco@..., jorge@..., andrea@...,
--          diego@..., rosa@...   (todos @tecnicita.pe)
-- Es idempotente: si el correo ya existe, no lo duplica.
-- =====================================================================

create extension if not exists pgcrypto;

do $$
declare
  r record;
  v_id uuid;
begin
  for r in
    select * from (values
      ('carlos@tecnicita.pe', 'Carlos Ramírez', 'electricidad', -5.189, -80.625, 4.8, 124, '987111222', 'Instalaciones y averías eléctricas del hogar.'),
      ('luis@tecnicita.pe', 'Luis Chávez', 'electricidad', -5.205, -80.64, 4.5, 87, '987333444', 'Cortocircuitos, tableros y cableado.'),
      ('marco@tecnicita.pe', 'Marco Salazar', 'gasfiteria', -5.18, -80.65, 4.7, 142, '987555666', 'Fugas, griferías y desagües.'),
      ('jorge@tecnicita.pe', 'Jorge Peña', 'gasfiteria', -5.215, -80.615, 4.3, 63, '987777888', 'Instalación de termas y tuberías.'),
      ('andrea@tecnicita.pe', 'Andrea Neyra', 'computo', -5.199, -80.63, 4.9, 203, '987999000', 'Formateo, redes y recuperación de datos.'),
      ('diego@tecnicita.pe', 'Diego Calle', 'computo', -5.17, -80.62, 4.4, 51, '987121212', 'Reparación de laptops y PC de escritorio.'),
      ('rosa@tecnicita.pe', 'Rosa Távara', 'electricidad', -5.2, -80.605, 4.6, 98, '987343434', 'Iluminación, enchufes y mantenimiento.')
    ) as v(correo, nombre, servicio, latitud, longitud, calificacion, trabajos, telefono, descripcion)
  loop
    if exists (select 1 from auth.users where email = r.correo) then
      continue;
    end if;
    v_id := gen_random_uuid();

    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, email_change, email_change_token_new, recovery_token
    ) values (
      '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
      r.correo, crypt('Tecnicita2026', gen_salt('bf')), now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object(
        'nombre', r.nombre, 'rol', 'tecnico', 'servicio', r.servicio,
        'telefono', r.telefono, 'descripcion', r.descripcion,
        'latitud', r.latitud, 'longitud', r.longitud
      ),
      now(), now(), '', '', '', ''
    );

    insert into auth.identities (
      id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
    ) values (
      gen_random_uuid(), v_id,
      jsonb_build_object('sub', v_id::text, 'email', r.correo, 'email_verified', true),
      'email', v_id::text, now(), now(), now()
    );

    update public.tecnicos
       set calificacion = r.calificacion, trabajos = r.trabajos, resenas = r.trabajos
     where id = v_id;
  end loop;
end $$;
