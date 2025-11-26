Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your have been added as trainer in the classroom module: 
{{classroomModuleName}}.<br /><br /><b>Description:</b> {{description}} <br/><b>Date: </b>{{startDateAndTime}} {{#if endDateAndTime}} to {{endDateAndTime}}{{/if}}<br />
<b>Venue:</b>{{venue}}. {{#if iltBatchsessions}}<br/><br/><tr><td><table width="100%" cellspacing="0" cellpadding="0" border="0"><tbody><tr><td width="10px" style="width:
 10px;"></td><td><table width="100%" cellspacing="0" cellpadding="10px" style="max-width: 600px; margin: 0 auto; border-collapse: collapse"><thead><tr 
 style="background-color:#2f96ea;color:#fff;font-weight:bold;"><td style="padding: 10px; min-width: 100px;">Session Name</td><td style="padding: 10px; min-width: 90px;">
 Start Date</td><td style="padding: 10px; min-width: 90px;">End Date</td><td style="padding: 10px; min-width: 90px;">Additional Note</td></tr></thead><tbody>{{#each iltBatchsessions}}<tr style="border-bottom: 1px solid #ddd;">
 <td style="padding: 10px;"> {{sessionName}}</td><td style="padding: 10px;">{{sessionStartDate}}</td><td style="padding: 10px;">{{sessionEndDate}}</td><td style="padding: 10px;">{{additionalNote}}</td></tr>{{/each}}
 </tbody></table></td> <td width="10px" style="width: 10px;"></td></tr></tbody></table></td></tr>{{/if}}' where Email_Type_Id = 28
GO