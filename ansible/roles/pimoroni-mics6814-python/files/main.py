#!/usr/bin/env python3

import logging
import os
import random
import sys
import time
from datetime import datetime
from mics6814 import MICS6814
from pprint import pprint
import paho.mqtt.client as mqtt
import json
import socket

# logging
logging.basicConfig(
    level=logging.DEBUG,
    format='%(asctime)-15s - %(message)s'
)


if os.name != 'posix':
    sys.exit('{} platform not supported'.format(os.name))

try:
    import psutil
except ImportError:
    print("The psutil library was not found. Run 'sudo -H pip install psutil' to install it.")
    sys.exit()


# <mqtt>
# Broker settings
BROKER_HOST = os.environ.get('BROKER_HOST', 'mqtt.home.arpa')
BROKER_PORT = int(os.environ.get('BROKER_PORT', '1883'))
TOPIC = f"environment/sensors/{socket.gethostname()}_mics6418"
LOCATION = os.environ.get('LOCATION')

def send_mqtt(payload_structure: dict):
    try:
        client = mqtt.Client()
        client.connect(BROKER_HOST, BROKER_PORT, 60)
        payload = json.dumps(payload_structure)
        client.publish(TOPIC, payload)
        client.disconnect()
    except:
        pass
# </mqtt>

# <demo_opts.py>
try:
    from luma.core.render import canvas
    from PIL import ImageFont

    from luma.core import cmdline, error
    from luma.core.virtual import terminal
    # ignore PIL debug messages
    logging.getLogger('PIL').setLevel(logging.ERROR)


    def display_settings(args):
        """
        Display a short summary of the settings.

        :rtype: str
        """
        iface = ''
        display_types = cmdline.get_display_types()
        if args.display not in display_types['emulator']:
            iface = 'Interface: {}\n'.format(args.interface)

        lib_name = cmdline.get_library_for_display_type(args.display)
        if lib_name is not None:
            lib_version = cmdline.get_library_version(lib_name)
        else:
            lib_name = lib_version = 'unknown'

        import luma.core
        version = 'luma.{} {} (luma.core {})'.format(
            lib_name, lib_version, luma.core.__version__)

        return 'Version: {}\nDisplay: {}\n{}Dimensions: {} x {}\n{}'.format(
            version, args.display, iface, args.width, args.height, '-' * 60)


    def get_device(actual_args=None):
        """
        Create device from command-line arguments and return it.
        """
        if actual_args is None:
            actual_args = sys.argv[1:]
        parser = cmdline.create_parser(description='luma.examples arguments')
        args = parser.parse_args(actual_args)

        if args.config:
            # load config from file
            config = cmdline.load_config(args.config)
            args = parser.parse_args(config + actual_args)

        print(display_settings(args))

        # create device
        try:
            device = cmdline.create_device(args)
        except error.Error as e:
            parser.error(e)

        return device

    def make_font(name, size):
        font_path = os.path.abspath(os.path.join(
            os.path.dirname(__file__), 'fonts', name))
        return ImageFont.truetype(font_path, size)



    class TextDisplay:
        def __init__(self, device=None):
            self._device = device or get_device()
            # for fontname, size in [(None, None), ("tiny.ttf", 6), ("ProggyTiny.ttf", 16), ("creep.bdf", 16), ("miscfs_.ttf", 12), ("FreePixel.ttf", 12)]:
            fontname, size = None, None
            font = make_font(fontname, size) if fontname else None
            self._term = terminal(self._device, font)
            self._term.animate = False

        def print(self, text):
            # term.println("Terminal mode demo")
            # term.println("------------------")
            # term.println("Uses any font to output text using a number of different print methods.")
            # term.println()
            # term.println("The '{0}' font supports a terminal size of {1}x{2} characters.".format(fontname, term.width, term.height))
            # term.println()
            # term.flush()

            # term.println("Progress bar")
            # term.println("------------")
            # for mill in range(0, 10001, 25):
            #     term.puts("\rPercent: {0:0.1f} %".format(mill / 100.0))
            #     term.flush()

            # time.sleep(2)
            # term.clear()
            # term.puts("Backspace test.")
            # term.flush()
            # time.sleep(2)
            # for _ in range(17):
            #     term.backspace()
            #     time.sleep(0.2)

            # time.sleep(2)
            # term.clear()
            self._term.println(text)
            # term.flush()

except:
    pass
# </demo_opts.py>





mics = MICS6814(0x18)

logging.basicConfig(
    format='%(asctime)s.%(msecs)03d %(levelname)-8s %(message)s',
    level=logging.INFO,
    datefmt='%Y-%m-%d %H:%M:%S')

print("""gas.py - Print readings from the MICS6814 Gas sensor.

Press Ctrl+C to exit!

""")

SHOW_OLED = False

try:
    if SHOW_OLED:
        disp = TextDisplay()
    mics.set_pwm_period(4096)
    mics.set_brightness(0.01)

    while True:
        if os.path.exists('location.lock'):
            with open('location.lock') as ifile:
                maybe_new_location = ifile.readlines()[-1].strip()
            if maybe_new_location != LOCATION:
                print('UPDATING LOCATION TO ', maybe_new_location)
                LOCATION = maybe_new_location
        rgb = [random.randint(0, 100) for _ in range(3)]
        r, g, b = rgb
        mics.set_led(r, g, b)

        try:
            readings = mics.read_all()
            info_text = " | ".join(str(readings).splitlines())
            logging.info(info_text)
            if SHOW_OLED:
                for line in str(readings).splitlines():
                    disp.print(line.replace('Volts', 'V').replace('Ohms', 'O'))
            payload = {
                'timestamp': int(time.time()),
                'location': LOCATION,
                'Oxidising.Ohms': readings.oxidising,
                'Reducing.Ohms': readings.reducing,
                'NH3.Ohms': readings.nh3,
                'ADC.Volts': readings.adc,
            }
            # pprint(payload)
            send_mqtt(payload)
        except Exception as e:
            print('WARN!', e)
            pass
        time.sleep(5.0)

except KeyboardInterrupt:
    pass
