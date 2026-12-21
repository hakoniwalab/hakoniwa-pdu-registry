using System;
using System.Collections.Generic;

using Hakoniwa.Pdu.CSharpV2;
using Hakoniwa.Pdu.CSharpV2.sensor_msgs;
using Hakoniwa.Pdu.CSharpV2.std_msgs;

namespace Hakoniwa.Pdu.CSharpV2.sensor_msgs
{
    public static class RelativeHumidityConverter
    {
        public static RelativeHumidity PduToMsg(byte[] binaryData)
        {
            var obj = new RelativeHumidity();
            var meta = PduMetaData.Parse(binaryData);
            BinaryReadRecursive(meta, binaryData, obj, PduMetaData.PduMetaDataSize);
            return obj;
        }

        public static byte[] MsgToPdu(RelativeHumidity obj)
        {
            var baseAllocator = new DynamicAllocator();
            var writer = new BinaryWriterContainer();
            BinaryWriteRecursive(0, writer, baseAllocator, obj);
            return PduRuntime.BuildPdu(baseAllocator, writer, 152);
        }

        public static void BinaryReadRecursive(PduMetaData meta, byte[] binaryData, RelativeHumidity obj, int baseOff)
        {
            obj.header = new Header();
            HeaderConverter.BinaryReadRecursive(meta, binaryData, obj.header, baseOff + 0);
            obj.relative_humidity = PduRuntime.ReadFloat64(binaryData, baseOff + 136);
            obj.variance = PduRuntime.ReadFloat64(binaryData, baseOff + 144);
        }

        public static void BinaryWriteRecursive(int parentOff, BinaryWriterContainer writer, DynamicAllocator allocator, RelativeHumidity obj)
        {
            HeaderConverter.BinaryWriteRecursive(parentOff + 0, writer, allocator, obj.header);
            allocator.Add(PduRuntime.GetBinaryForFloat64(obj.relative_humidity), parentOff + 136);
            allocator.Add(PduRuntime.GetBinaryForFloat64(obj.variance), parentOff + 144);
        }
    }
}
