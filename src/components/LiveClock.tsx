import { useEffect, useState, type CSSProperties } from "react";
import { format } from "date-fns";
import { formatDate } from "@/lib/format";

/**
 * Isolated 1-second clock so the ticking state never forces AppLayout or
 * whole pages (Accounting, CustomersPanel, NewInvoiceCard) to re-render.
 */
export function LiveClock({
  pattern = "hh:mm:ss a",
  bangla = false,
  className,
  style,
}: {
  pattern?: string;
  bangla?: boolean;
  className?: string;
  style?: CSSProperties;
}) {
  const [time, setTime] = useState<Date>(() => new Date());

  useEffect(() => {
    const id = window.setInterval(() => setTime(new Date()), 1000);
    return () => window.clearInterval(id);
  }, []);

  return (
    <span className={className} style={style}>
      {bangla ? formatDate(time, pattern) : format(time, pattern)}
    </span>
  );
}
