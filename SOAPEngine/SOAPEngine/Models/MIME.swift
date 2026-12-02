//
//  MIME.swift
//  SOAPEngine
//
//  Created by Priore on 26/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/// Short name of `SOAPEngine.MIME`.
public typealias MIME = SOAPEngine.MIME

@objc public extension SOAPEngine
{
    /**
        MIME part for SOAP-MTOM message: an attachment of the request, or a part of the reply.

        To send one, set `enableMTOM` with a SOAP version and use the object as the value of a parameter.

        Example :

            let part = MIME(data: pdf)
            part.type = "application/pdf"
            soap.enableMTOM = true
            soap.setParam(part, forKey: "Document")
     */
    @objc class MIME: NSObject
    {
        /// Corresponds to the *Content-ID* of MIME part.
        @objc public var id: String {
            didSet {
                self.attributes[SOAPEngine.Constants.Strings.href] = SOAPEngine.Constants.MTOM.cid.format(self.id)
            }
        }
        
        /**
            Corresponds to the *Content-Type* of MIME part.
         
            Default value "*application/octet-stream*".

            see also: [Content-Type](https://developer.mozilla.org/en-US/docs/Web/HTTP/Basics_of_HTTP/MIME_types)
         */
        @objc public var type: String
        /**
            Corresponds to the Content-Transfer-Encoding of MIME part.
         
            Default value "*binary*".
         
            see also: [Content-Transfer-Encoding](https://www.w3.org/Protocols/rfc1341/5_Content-Transfer-Encoding.html)

         */
        @objc public var encoding: String
        /**
            Corresponds to the *Content-Disposition* of MIME part.
         
            Optional value.
         
            see also: [Content-Disposition](https://developer.mozilla.org/en-US/docs/Web/HTTP/Headers/Content-Disposition)
         */
        @objc public var disposition: String?
        /// Corresponds to the *data* of MIME part.
        @objc public var data: Data = Data()
        /// Return or sets attributes for XML *Include* tag.
        @objc public var attributes: SOAPEngine.Attributes = [:]
                
        /// Creates an empty part with a new random `id`, type `application/octet-stream` and encoding `binary`.
        @objc public override init() {
            
            self.id = String.uuid
            self.type = SOAPEngine.Constants.MTOM.octetStream
            self.encoding = SOAPEngine.Constants.Encoding.binaryType
            self.attributes[SOAPEngine.Constants.Strings.href] = SOAPEngine.Constants.MTOM.cid.format(self.id)

            super.init()
        }
        
        /**
            Creates a MIME part with data. The `type` is detected from the first bytes of the data: set it when you know it.

            Example :

                let part = MIME(data: try Data(contentsOf: fileURL))

            - Parameter data: content of the part.
         */
        @objc public convenience init(data: Data) {
            self.init()
            
            self.data = data
            self.type = data.contentType
        }
                
        /// Return the *Include* tag with attributes.
        internal var xmlInclude: String {
            return SOAPEngine.Constants.MTOM.includeTag.format(self.attributes.stringAttributes)
        }

        /// Return a dictionary with key/values.
        internal var dictionary: SOAPEngine.Dictionary
        {
            // IMPORTANT! do not include the XML and DATA properties to
            // keep the dictionary compliant with the decodable protocol
            return [
                "id": self.id,
                SOAPEngine.Constants.Strings.type: self.type,
                SOAPEngine.Constants.Strings.encoding: self.encoding,
                SOAPEngine.Constants.Strings.disposition: self.disposition as Any,
                SOAPEngine.Constants.Strings.attributes: self.attributes
            ]
        }
    }
}

internal extension Array where Element == MIME
{
    /// Encode SOAP-MTOM data to MIME part. Delimiters and headers are UTF-8 whatever the encoding of the XML.
    /// `nil` when a text of the headers holds a control character: a line break would add headers, or a delimiter, of its own.
    func mime(boundary: String) -> Data?
    {
        var ret = Data()
        
        for mime in self {
            // each one is read once: what is checked is what is written
            let (type, encoding, id, value) = (mime.type, mime.encoding, mime.id, mime.disposition)
            if [type, encoding, id, value ?? ""].contains(where: { $0.hasControlCharacter }) { return nil }
            
            let disposition = value.map { "Content-Disposition: \($0)\r\n" }
            let part = SOAPEngine.Constants.MTOM.dataContentType.format(boundary, type, encoding, id, disposition)
            
            ret.append(Data(part.utf8))
            ret.append(mime.data)
        }
        
        // end of MTOM message
        let part = SOAPEngine.Constants.MTOM.lastPart.format(boundary)
        ret.append(Data(part.utf8))

        return ret
    }
}

internal extension Array where Element == Data
{
    /// Decodes the parts of a multipart message: each one is what lies between two delimiters.
    /// The headers, in ASCII whatever the encoding of the XML, end at the first empty line; the data is taken as it is.
    func mime() -> [MIME]
    {
        let lineBreak = Data("\r\n".utf8)
        let emptyLine = Data("\r\n\r\n".utf8)
        
        return self.compactMap { section in
            guard let end = section.range(of: emptyLine) else { return nil }
            
            let mime = MIME()
            let bytes = section[section.startIndex..<end.lowerBound]
            let headers = String(data: bytes, encoding: .utf8) ?? String(data: bytes, encoding: .isoLatin1) ?? ""
            for line in headers.components(separatedBy: "\r\n") {
                guard let colon = line.firstIndex(of: ":") else { continue }
                let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                switch line[..<colon].trimmingCharacters(in: .whitespaces).lowercased() {
                    case "content-id": mime.id = value
                    case "content-type": mime.type = value
                    case "content-transfer-encoding": mime.encoding = value
                    case "content-disposition": mime.disposition = value
                    default: break
                }
            }
            
            // the last line break belongs to the delimiter that follows
            var body = section[end.upperBound...]
            if body.suffix(lineBreak.count) == lineBreak {
                body = body.dropLast(lineBreak.count)
            }
            mime.data = Data(body)
            
            return mime
        }
    }
}
