-- Self-check of migration 046 (admins told about new orders) on a throw-away database. Results are raised at the
-- end, so nothing is kept.
DO $$
DECLARE r TEXT := 'NEW ORDER NOTIFICATION CHECK'; a UUID := gen_random_uuid(); o UUID; n INT; m TEXT;
BEGIN
  INSERT INTO auth.users (id, email) VALUES (a, 'admin-check@example.com');
  INSERT INTO public.user_profiles (id, email, full_name, role) VALUES (a, 'admin-check@example.com', 'Check Admin', 'admin')
    ON CONFLICT (id) DO UPDATE SET role = 'admin';
  -- 1-2: an online order notifies the admin, naming the customer, order and down payment
  INSERT INTO public.orders (order_ref, customer_name, pickup_type, product_name, quantity, amount, payment_method)
    VALUES ('N-1', 'Juan Dela Cruz', 'pickup', 'Ash Dining Chair', 1, 4000, 'store') RETURNING id INTO o;
  SELECT count(*), max(message) INTO n, m FROM public.notifications WHERE user_id = a AND entity_id = o;
  r := r || E'\n' || CASE WHEN n = 1 THEN 'PASS' ELSE 'FAIL' END || ' admin notified of an online order (' || n || ')';
  r := r || E'\n' || CASE WHEN m LIKE '%Juan Dela Cruz%N-1%Ash Dining Chair%pick-up%down payment%' THEN 'PASS' ELSE 'FAIL' END
              || ' message: ' || COALESCE(m, '(none)');
  -- 3: a walk-in order (entered by the admin) does not
  INSERT INTO public.orders (order_ref, customer_name, pickup_type, product_name, quantity, amount, payment_method, order_source)
    VALUES ('N-2', 'Walk-in', 'pickup', 'Stool', 1, 900, 'store', 'walk_in') RETURNING id INTO o;
  SELECT count(*) INTO n FROM public.notifications WHERE user_id = a AND entity_id = o;
  r := r || E'\n' || CASE WHEN n = 0 THEN 'PASS' ELSE 'FAIL' END || ' no notification for a walk-in order';
  RAISE EXCEPTION '%', r;
END $$;
