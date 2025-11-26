Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You have been added as a {{status}}
 participant for the classroom module: {{classroomModuleName}} (under {{skillName}}). Below are the details of your batch: <br /><br /><b>Description:</b>
  {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br/><b>Venue:</b>{{venue}}
  .{{#if iltBatchsessions}}<br/><br/><tr><td><table width="100%" cellspacing="0" cellpadding="0" border="0"><tbody><tr><td width="10px" style="width: 
  10px;"></td><td><table width="100%" cellspacing="0" cellpadding="10px" style="max-width: 600px; margin: 0 auto; border-collapse: collapse"><thead>
  <tr style="background-color:#2f96ea;color:#fff;font-weight:bold;"><td style="padding: 10px; min-width: 100px;">Session Name</td><td style="padding: 
  10px; min-width: 90px;">Start Date</td><td style="padding: 10px; min-width: 90px;">End Date</td><td style="padding: 10px; min-width: 90px;">Additional Note</td></tr></thead><tbody>{{#each iltBatchsessions}}
  <tr style="border-bottom: 1px solid #ddd;"><td style="padding: 10px;"> {{sessionName}}</td><td style="padding: 10px;">{{sessionStartDate}}
  </td><td style="padding: 10px;">{{sessionEndDate}}</td><td style="padding: 10px;">{{additionalNote}}</td></tr>{{/each}}</tbody></table></td> <td width="10px" style="width: 10px;"></td></tr>
  </tbody></table></td></tr>{{/if}}' where Email_Type_Id = 16
GO

Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Please note that your enrolment status for the classroom module:
 {{classroomModuleName}} (under {{skillName}}) has been changed from {{fromStatus}} to {{toStatus}}. For your reference, below are the details of your batch:
  <br /><br /><b>Description:</b> {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:
  </b>{{venue}}.{{#if iltBatchsessions}}<br/><br/><tr><td><table width="100%" cellspacing="0" cellpadding="0" border="0"><tbody><tr><td width="10px" style="width:
   10px;"></td><td><table width="100%" cellspacing="0" cellpadding="10px" style="max-width: 600px; margin: 0 auto; border-collapse: collapse"><thead><tr 
   style="background-color:#2f96ea;color:#fff;font-weight:bold;"><td style="padding: 10px; min-width: 100px;">Session Name</td><td style="padding: 10px; min-width: 
   90px;">Start Date</td><td style="padding: 10px; min-width: 90px;">End Date</td><td style="padding: 10px; min-width: 90px;">Additional Note</td></tr></thead><tbody>{{#each iltBatchsessions}}<tr style="border-bottom: 
   1px solid #ddd;"><td style="padding: 10px;"> {{sessionName}}</td><td style="padding: 10px;">{{sessionStartDate}}</td><td style="padding: 10px;">{{sessionEndDate}}
   </td><td style="padding: 10px;">{{additionalNote}}</td></tr>{{/each}}</tbody></table></td> <td width="10px" style="width: 10px;"></td></tr></tbody></table></td></tr>{{/if}}' where Email_Type_Id = 17
GO

Update Constants_Email_Types set Email_Header_Text =  'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your participation has been confirmed in the classroom module:
 {{classroomModuleName}}.<br /><br /><b>Description:</b> {{description}} <br/><b>Date: </b>{{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}
 <br /><b>Venue:</b>{{venue}}.{{#if iltBatchsessions}}<br/><br/><tr><td><table width="100%" cellspacing="0" cellpadding="0" border="0"><tbody><tr><td width="10px" 
 style="width: 10px;"></td><td><table width="100%" cellspacing="0" cellpadding="10px" style="max-width: 600px; margin: 0 auto; border-collapse: collapse"><thead>
 <tr style="background-color:#2f96ea;color:#fff;font-weight:bold;"><td style="padding: 10px; min-width: 100px;">Session Name</td><td style="padding: 10px; min-width: 90px;">
 Start Date</td><td style="padding: 10px; min-width: 90px;">End Date</td><td style="padding: 10px; min-width: 90px;">Additional Note</td></tr></thead><tbody>{{#each iltBatchsessions}}<tr style="border-bottom: 1px solid #ddd;">
 <td style="padding: 10px;"> {{sessionName}}</td><td style="padding: 10px;">{{sessionStartDate}}</td><td style="padding: 10px;">{{sessionEndDate}}</td><td style="padding: 10px;">{{additionalNote}}</td></tr>{{/each}}
 </tbody></table></td> <td width="10px" style="width: 10px;"></td></tr></tbody></table></td></tr>{{/if}}' where Email_Type_Id = 22
GO

Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your participation has been waitlisted in the classroom module:
 {{classroomModuleName}}.<br /><br /><b>Description:</b> {{description}} <br/><b>Date: </b>{{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:
 </b>{{venue}}. <br/><br/>We thank you for your interest, and we will update you when a confirmed spot opens up.{{#if iltBatchsessions}}<br/><br/><tr><td><table width="100%" 
 cellspacing="0" cellpadding="0" border="0"><tbody><tr><td width="10px" style="width: 10px;"></td><td><table width="100%" cellspacing="0" cellpadding="10px" style="max-width: 600px;
  margin: 0 auto; border-collapse: collapse"><thead><tr style="background-color:#2f96ea;color:#fff;font-weight:bold;"><td style="padding: 10px; min-width: 100px;">Session Name</td><td
   style="padding: 10px; min-width: 90px;">Start Date</td><td style="padding: 10px; min-width: 90px;">End Date</td><td style="padding: 10px; min-width: 90px;">Additional Note</td></tr></thead><tbody>{{#each iltBatchsessions}}<tr style="border-bottom: 
   1px solid #ddd;"><td style="padding: 10px;"> {{sessionName}}</td><td style="padding: 10px;">{{sessionStartDate}}</td><td style="padding: 10px;">{{sessionEndDate}}</td><td style="padding: 10px;">{{additionalNote}}</td></tr>{{/each}}
   </tbody></table></td> <td width="10px" style="width: 10px;"></td></tr></tbody></table></td></tr>{{/if}}' where Email_Type_Id =23
GO


Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: {{classroomModuleName}} in which you were 
enrolled as a confirmed/waitlisted participant has been updated.<br/><br/><br/><br/> Below are the <b>New details</b> for your batch:<br /><br/><b>Description:</b>
 {{description}} <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. {{#if iltBatchsessions}}<br/>
 <br/><tr><td><table width="100%" cellspacing="0" cellpadding="0" border="0"><tbody><tr><td width="10px" style="width: 10px;"></td><td><table width="100%" cellspacing="0"
  cellpadding="10px" style="max-width: 600px; margin: 0 auto; border-collapse: collapse"><thead><tr style="background-color:#2f96ea;color:#fff;font-weight:bold;">
  <td style="padding: 10px; min-width: 100px;">Session Name</td><td style="padding: 10px; min-width: 90px;">Start Date</td><td style="padding: 10px; min-width: 90px;">
  End Date</td><td style="padding: 10px; min-width: 90px;">Additional Note</td></tr></thead><tbody>{{#each iltBatchsessions}}<tr style="border-bottom: 1px solid #ddd;"><td style="padding: 10px;"> {{sessionName}}</td><td style="padding: 
  10px;">{{sessionStartDate}}</td><td style="padding: 10px;">{{sessionEndDate}}</td><td style="padding: 10px;">{{additionalNote}}</td></tr>{{/each}}</tbody></table></td> <td width="10px" style="width: 10px;"></td></tr></tbody>
  </table></td></tr>{{/if}} <br/><br/>We apologise for the inconvenience.' where Email_Type_Id = 27
GO

Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your have been added as trainer in the classroom module: 
{{classroomModuleName}}.<br /><br /><b>Description:</b> {{description}} <br/><b>Date: </b>{{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br />
<b>Venue:</b>{{venue}}. {{#if iltBatchsessions}}<br/><br/><tr><td><table width="100%" cellspacing="0" cellpadding="0" border="0"><tbody><tr><td width="10px" style="width:
 10px;"></td><td><table width="100%" cellspacing="0" cellpadding="10px" style="max-width: 600px; margin: 0 auto; border-collapse: collapse"><thead><tr 
 style="background-color:#2f96ea;color:#fff;font-weight:bold;"><td style="padding: 10px; min-width: 100px;">Session Name</td><td style="padding: 10px; min-width: 90px;">
 Start Date</td><td style="padding: 10px; min-width: 90px;">End Date</td><td style="padding: 10px; min-width: 90px;">Additional Note</td></tr></thead><tbody>{{#each iltBatchsessions}}<tr style="border-bottom: 1px solid #ddd;">
 <td style="padding: 10px;"> {{sessionName}}</td><td style="padding: 10px;">{{sessionStartDate}}</td><td style="padding: 10px;">{{sessionEndDate}}</td><td style="padding: 10px;">{{additionalNote}}</td></tr>{{/each}}
 </tbody></table></td> <td width="10px" style="width: 10px;"></td></tr></tbody></table></td></tr>{{/if}}' where Email_Type_Id = 28
GO

Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: {{classroomModuleName}}
 in which you were a trainer has been updated.<br/><br/><br/><br/> Below are the <b>New details</b> for your batch:<br /><br/><b>Description:</b> {{description}} 
 <br/><b>Date:</b> {{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br /><b>Venue:</b>{{venue}}. {{#if iltBatchsessions}}<br/><br/><tr><td>
 <table width="100%" cellspacing="0" cellpadding="0" border="0"><tbody><tr><td width="10px" style="width: 10px;"></td><td><table width="100%" cellspacing="0" 
 cellpadding="10px" style="max-width: 600px; margin: 0 auto; border-collapse: collapse"><thead><tr style="background-color:#2f96ea;color:#fff;font-weight:bold;">
 <td style="padding: 10px; min-width: 100px;">Session Name</td><td style="padding: 10px; min-width: 90px;">Start Date</td><td style="padding: 10px; min-width: 90px;">
 End Date</td><td style="padding: 10px; min-width: 90px;">Additional Note</td></tr></thead><tbody>{{#each iltBatchsessions}}<tr style="border-bottom: 1px solid #ddd;"><td style="padding: 10px;"> {{sessionName}}</td><td style="padding: 10px;">
 {{sessionStartDate}}</td><td style="padding: 10px;">{{sessionEndDate}}</td><td style="padding: 10px;">{{additionalNote}}</td></tr>{{/each}}</tbody></table></td> <td width="10px" style="width: 10px;"></td></tr></tbody></table>
 </td></tr>{{/if}}  <br/><br/>We apologise for the inconvenience. ' where Email_Type_Id = 29
GO
