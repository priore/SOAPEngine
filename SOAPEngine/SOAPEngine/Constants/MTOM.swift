//
//  MTOM.swift
//  SOAPEngine
//
//  Created by Priore on 09/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension SOAPEngine.Constants
{
    /// Templates of the multipart messages of **MTOM**.
    struct MTOM
    {
        /// MTOM with SOAP 1.1.
        struct SOAP1_1
        {
            // %0 MIME part identification
            /// `Content-Type` header of the request.
            static let headerContentType: String = "multipart/related; type=\"application/xop+xml\"; start=\"<rootpart@tempuri.org>\"; start-info=\"text/xml\"; boundary=\"----=_Part_%0\""

            // %0 MIME part identification
            // %1 character set
            /// Headers of the first part, the XML.
            static let mimeContentType: String = """
                \r\n------=_Part_%0\r
                Content-Type: application/xop+xml; charset=%1; type="text/xml"\r
                Content-Transfer-Encoding: 8bit\r
                Content-ID: <rootpart@tempuri.org>\r\n\r\n
                """

        }
        
        /// MTOM with SOAP 1.2.
        struct SOAP1_2
        {
            // %0 SOAP Action
            // %1 MIME part identification
            /// `Content-Type` header of the request.
            static let headerContentType: String = "multipart/related; type=\"application/xop+xml\"; start=\"<rootpart@tempuri.org>\"; start-info=\"application/soap+xml\"; action=\"%0\"; boundary=\"----=_Part_%1\""

            // %0 MIME part identification
            // %1 character set
            // %2 SOAP Action
            /// Headers of the first part, the XML.
            static let mimeContentType: String = """
                \r\n------=_Part_%0\r
                Content-Type: application/xop+xml; charset=%1; type="application/soap+xml"; action="%2"\r
                Content-Transfer-Encoding: 8bit\r
                Content-ID: <rootpart@tempuri.org>\r\n\r\n
                """
        }
        
        // %0 identification for attachment
        /// Address by which the XML refers to a part.
        static let cid: String = "cid:%0"

        /// Type of data of unknown content.
        static let octetStream: String = "application/octet-stream"
        
        // %0 SOAP Action
        // %1 URI
        /// WS-Addressing header of SOAP 1.2.
        static let wsaHeader: String = "<wsa:Action>%0</wsa:Action><wsa:To>%1</wsa:To>"
        
        // %0 attributes
        /// `xop:Include` element that stands for an attachment.
        static let includeTag: String = "<xop:Include %0 />"
        
        // %0 MIME part identification
        /// Delimiter that closes the message.
        static let lastPart: String = "\r\n------=_Part_%0--\r\n"
        
        // %0 MIME part identification
        // %1 Content-Type
        // %2 Content-Transfer-Encoding
        // %3 Content-ID
        // %4 Content-Disposition header line with its line break, or nothing
        /// Delimiter and headers of an attachment.
        static let dataContentType: String = """
                \r\n------=_Part_%0\r
                Content-Type: %1\r
                Content-Transfer-Encoding: %2\r
                Content-ID: <%3>\r
                %4\r\n
                """
    }
}
