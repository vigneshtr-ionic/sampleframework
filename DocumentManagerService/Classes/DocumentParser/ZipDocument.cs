using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Web;

namespace DocumentManagerService.Classes.DocumentParser
{
    public class ZipDocument : ZipArchive
    {
        public ZipDocument() : base(new MemoryStream())
        {
            
        }
        public ZipDocument(Stream stream) : base(stream)
        {
        }

        public ZipDocument(Stream stream, ZipArchiveMode mode) : base(stream, mode)
        {
        }

        public ZipDocument(Stream stream, ZipArchiveMode mode, bool leaveOpen) : base(stream, mode, leaveOpen)
        {
        }

        public ZipDocument(Stream stream, ZipArchiveMode mode, bool leaveOpen, Encoding entryNameEncoding) : base(stream, mode, leaveOpen, entryNameEncoding)
        {
        }
    }
}