-- 046: tell every admin when a customer places an order. Checkout only notified the customer: the notifications
-- policy lets a user write only their own notifications, so the customer's page cannot notify an admin. A trigger
-- (SECURITY DEFINER, like the scan and cancel notifications) does it instead. Walk-in orders are entered by an
-- admin, so they do not notify. Run by hand in the Supabase SQL editor after 045.

CREATE OR REPLACE FUNCTION public.notify_admins_new_order()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF NEW.order_source = 'online' THEN
        PERFORM public.notify_admins(
            'New order placed',
            format('%s placed order %s (%s) for %s. Total ₱%s; down payment ₱%s to collect in cash at the store.',
                   COALESCE(NULLIF(NEW.customer_name, ''), 'A customer'), NEW.order_ref,
                   COALESCE(NEW.product_name, 'furniture'),
                   CASE WHEN NEW.pickup_type = 'delivery' THEN 'delivery' ELSE 'pick-up' END,
                   to_char(COALESCE(NEW.amount, 0) + COALESCE(NEW.delivery_fee, 0), 'FM999,999,990'),
                   to_char(COALESCE(NEW.down_payment, 0), 'FM999,999,990')),
            'info', NEW.id);
    END IF;
    RETURN NEW;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.notify_admins_new_order() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_notify_admins_new_order ON public.orders;
CREATE TRIGGER trg_notify_admins_new_order AFTER INSERT ON public.orders
    FOR EACH ROW EXECUTE FUNCTION public.notify_admins_new_order();
