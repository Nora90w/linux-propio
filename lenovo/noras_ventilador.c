// Nora's Build: "Extreme Cooling" de Lenovo Legion (ventilador siempre al maximo).
// Escribe el registro 0xBD del EC con ec_write() del kernel: funciona con Secure Boot
// y lockdown activos porque el modulo va firmado (DKMS + MOK). No toca /dev/port ni ec_sys.
#include <linux/module.h>
#include <linux/acpi.h>
#include <linux/dmi.h>
#include <linux/workqueue.h>

#define REG 0xBD
#define ON  0x40


static bool activo = true;
static struct delayed_work trabajo;

static void aplicar(struct work_struct *w)
{
	u8 v = 0;
	if (!ec_read(REG, &v)) {
		/* Solo se toca el bit 0x40: los demás bits del registro son de otras funciones */
		u8 want = activo ? (v | ON) : (v & ~ON);
		if (v != want)
			ec_write(REG, want);
	}
	if (activo)
		schedule_delayed_work(&trabajo, 5 * HZ);
}

static int set_activo(const char *val, const struct kernel_param *kp)
{
	int r = param_set_bool(val, kp);
	if (!r) {
		cancel_delayed_work_sync(&trabajo);
		schedule_delayed_work(&trabajo, 0);
	}
	return r;
}
static const struct kernel_param_ops ops = { .set = set_activo, .get = param_get_bool };
module_param_cb(activo, &ops, &activo, 0644);
MODULE_PARM_DESC(activo, "1 = ventilador siempre al maximo, 0 = normal");

static int __init ini(void)
{
	const char *ven = dmi_get_system_info(DMI_SYS_VENDOR);
	const char *ver = dmi_get_system_info(DMI_PRODUCT_VERSION);
	u8 v = 0;

	if (!ven || !ver || !strstr(ven, "LENOVO") || (!strstr(ver, "Legion") && !strstr(ver, "Lenovo Y"))) {
		pr_info("noras_ventilador: no es Lenovo Legion/Y, no hago nada\n");
		return -ENODEV;
	}
	if (ec_read(REG, &v) || (v != 0x00 && v != 0x40 && v != 0x80)) {
		pr_info("noras_ventilador: registro 0x%x=0x%x no valido, no hago nada\n", REG, v);
		return -ENODEV;
	}
	pr_info("noras_ventilador: %s (0x%x=0x%x), activo=%d\n", ver, REG, v, activo);
	pr_info("noras_ventilador: v1.1 solo cambia el bit 0x40\n");
	INIT_DELAYED_WORK(&trabajo, aplicar);
	schedule_delayed_work(&trabajo, 0);
	return 0;
}

static void __exit fin(void)
{
	u8 v = 0;
	cancel_delayed_work_sync(&trabajo);
	if (!ec_read(REG, &v))
		ec_write(REG, v & ~ON);
}

module_init(ini);
module_exit(fin);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Nora's Build: ventilador siempre encendido en Lenovo Legion");
