<?xml version="1.0" encoding="UTF-8" ?>
<!--
  DITA topic to HTML for the Serna help.

  Uses the DITA Open Toolkit 1.2 XSLT shipped with the DITA plugin
  (serna/dist/plugins/dita/DITA-OT1.2-src), which works with xsltproc, so
  that the help can be built without a separate DITA Open Toolkit and Java
  installation (see serna/docutils/dita2html.py).
-->
<xsl:stylesheet version="1.0"
                xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

<xsl:import href="../../../dist/plugins/dita/DITA-OT1.2-src/xsl/dita2xhtml.xsl"/>

<!-- Links between topics point to the generated .html files; the help
     sources mix .xml and .dita topic files -->
<xsl:param name="DITAEXT" select="'.xml'"/>
<xsl:param name="OUTEXT" select="'.html'"/>

<!-- Center images placed as figures, as the DITA-OT 1.4 based stylesheet
     did -->
<xsl:template match="*[contains(@class,' topic/image ')][@placement='break']">
  <div class="imagecenter">
    <img src="{@href}">
      <xsl:if test="@alt"><xsl:attribute name="alt"><xsl:value-of select="@alt"/></xsl:attribute></xsl:if>
      <xsl:if test="@width"><xsl:attribute name="width"><xsl:value-of select="@width"/></xsl:attribute></xsl:if>
      <xsl:if test="@height"><xsl:attribute name="height"><xsl:value-of select="@height"/></xsl:attribute></xsl:if>
    </img>
  </div>
</xsl:template>

<xsl:output method="html"
            encoding="UTF-8"
            indent="no"
            omit-xml-declaration="yes"
            doctype-system="http://www.w3.org/TR/html4/loose.dtd"
            doctype-public="-//W3C//DTD HTML 4.01 Transitional//EN"
/>

</xsl:stylesheet>
