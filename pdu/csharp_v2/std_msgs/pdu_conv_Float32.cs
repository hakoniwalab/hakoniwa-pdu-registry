using System;
using System.Collections.Generic;

using Hakoniwa.Pdu.CSharpV2;
using Hakoniwa.Pdu.CSharpV2.std_msgs;

namespace Hakoniwa.Pdu.CSharpV2.std_msgs
{
    public static class Float32Converter
    {
        public static Float32 PduToMsg(byte[] binaryData)
        {
            var obj = new Float32();
            var meta = PduMetaData.Parse(binaryData);
            BinaryReadRecursive(meta, binaryData, obj, PduMetaData.PduMetaDataSize);
            return obj;
        }

        public static byte[] MsgToPdu(Float32 obj)
        {
            var baseAllocator = new DynamicAllocator();
            var writer = new BinaryWriterContainer();
            BinaryWriteRecursive(0, writer, baseAllocator, obj);
            return PduRuntime.BuildPdu(baseAllocator, writer, 8);
        }

        public static void BinaryReadRecursive(PduMetaData meta, byte[] binaryData, Float32 obj, int baseOff)
        {
            obj.data = PduRuntime.ReadFloat32(binaryData, baseOff + 0);
        }

        public static void BinaryWriteRecursive(int parentOff, BinaryWriterContainer writer, DynamicAllocator allocator, Float32 obj)
        {
            allocator.Add(PduRuntime.GetBinaryForFloat32(obj.data), parentOff + 0);
        }
    }
}
