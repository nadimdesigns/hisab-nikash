import AppLayout from "@/components/AppLayout";
import CustomersPanel from "@/components/sales/CustomersPanel";
import { useBusinessProfile } from "@/lib/businessProfile";

export default function Customers() {
  const { p } = useBusinessProfile();
  return (
    <AppLayout title={p.nav.people}>
      <CustomersPanel />
    </AppLayout>
  );
}
