using System;
using System.Collections.Generic;

using Hakoniwa.Pdu.CSharpV2;
using Hakoniwa.Pdu.CSharpV2.hako_msgs;

namespace Hakoniwa.Pdu.CSharpV2.hako_msgs
{
    public static class HakoDroneCmdHeaderConverter
    {
        public static HakoDroneCmdHeader PduToMsg(byte[] binaryData)
        {
            var obj = new HakoDroneCmdHeader();
            var meta = PduMetaData.Parse(binaryData);
            BinaryReadRecursive(meta, binaryData, obj, PduMetaData.PduMetaDataSize);
            return obj;
        }

        public static byte[] MsgToPdu(HakoDroneCmdHeader obj)
        {
            var baseAllocator = new DynamicAllocator();
            var writer = new BinaryWriterContainer();
            BinaryWriteRecursive(0, writer, baseAllocator, obj);
            return PduRuntime.BuildPdu(baseAllocator, writer, 16);
        }

        public static void BinaryReadRecursive(PduMetaData meta, byte[] binaryData, HakoDroneCmdHeader obj, int baseOff)
        {
            obj.request = PduRuntime.ReadBool(binaryData, baseOff + 0);
            obj.result = PduRuntime.ReadBool(binaryData, baseOff + 4);
            obj.result_code = PduRuntime.ReadInt32(binaryData, baseOff + 8);
        }

        public static void BinaryWriteRecursive(int parentOff, BinaryWriterContainer writer, DynamicAllocator allocator, HakoDroneCmdHeader obj)
        {
            allocator.Add(PduRuntime.GetBinaryForBool(obj.request), parentOff + 0);
            allocator.Add(PduRuntime.GetBinaryForBool(obj.result), parentOff + 4);
            allocator.Add(PduRuntime.GetBinaryForInt32(obj.result_code), parentOff + 8);
        }
    }
}
