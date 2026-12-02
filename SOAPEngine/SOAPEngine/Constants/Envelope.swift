//
//  Envelope.swift
//  SOAPEngine
//
//  Created by Priore on 09/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension SOAPEngine.Constants
{
    /// Templates of the envelopes and their content types.
    struct Envelope
    {
        /// **SOAP** 1.1, also used by WCF `basicHttpBinding`.
        struct SOAP1_1 {
            
            // %0 character set
            /// `Content-Type` of the request; also the `Accept` header.
            static let contentType: String = "text/xml; charset=%0"

            // %0 xml header
            // %1 SOAP namespace
            // %2 additional envelope attributes
            // %3 SOAP header content
            // %4 Body tag attributes
            // %5 SOAP Action
            // %6 SOAP action namespace
            // %7 additional attributes
            // %8 message content
            /// Envelope of the request.
            static let XML: String = """
                %0<%1:Envelope xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:%1="http://schemas.xmlsoap.org/soap/envelope/" %2>
                    <%1:Header>%3</%1:Header>
                    <%1:Body%4><%5%6%7>%8</%5></%1:Body>
                </%1:Envelope>
                """
        }
        
        /// **SOAP** 1.2.
        struct SOAP1_2 {

            // %0 character set
            // %1 SOAP Action
            /// `Content-Type`, which carries the **SOAPAction**.
            static let contentType: String = "text/xml; charset=%0; action=\"%1\""

            // %0 xml header
            // %1 SOAP namespace
            // %2 additional envelope attributes
            // %3 SOAP header content
            // %4 Body tag attributes
            // %5 SOAP Action
            // %6 SOAP action namespace
            // %7 additional attributes
            // %8 message content
            /// Envelope of the request.
            static let XML: String = """
                %0<%1:Envelope xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:%1="http://www.w3.org/2003/05/soap-envelope" xmlns:wsa="http://www.w3.org/2005/08/addressing" %2>
                    <%1:Header>%3</%1:Header>
                    <%1:Body%4><%5%6%7>%8</%5></%1:Body>
                </%1:Envelope>
                """

        }
    }
}
