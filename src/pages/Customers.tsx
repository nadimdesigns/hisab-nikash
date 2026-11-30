import AppLayout from "@/components/AppLayout";
import CustomersPanel from "@/components/sales/CustomersPanel";
import SavingsPanel from "@/components/SavingsPanel";
import { useBusinessProfile } from "@/lib/businessProfile";

export default function Customers() {
  const { p } = useBusinessProfile();
  return (
    <AppLayout title={p.nav.people}>
      {p.key === "personal" ? <SavingsPanel /> : <CustomersPanel />}
    </AppLayout>
  );
}
