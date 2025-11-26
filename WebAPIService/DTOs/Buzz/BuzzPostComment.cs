using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Buzz
{
    public class BuzzPostComment
    {
        public int buzzPostId { get; set; }
        public int viewId { get; set; }
        public int authorId { get; set; }
        public int commentId { get; set; }
        public string textComment { get; set; }
        public string videoComment { get; set; }
        public string audioComment { get; set; }
        public DateTime updatedOn { get; set; }
        public DateTime commentedOn { get; set; }
        public string commentedUserName { get; set; }
        public string commentedUserImage { get; set; }
        public bool commentedByTeacher { get; set; }
        public int replyToCommentId { get; set; }
        public int replyCount { get; set; }
        public List<FileAttachment.FileAttachment> commentAttachments { get; set; }
        public bool hasAttachments { get; set; }

        public BuzzPostComment()
        {
            commentAttachments = new List<FileAttachment.FileAttachment>();
        }
    }

    public class EditCommentRequest : BuzzPostComment
    {
        public List<int> deletedAttachmentIds { get; set; }
    }
    public class BuzzPostCommentFileAttachments : BuzzPostComment
    {
        public string commentedUserContext { get; set; }
        public List<FileAttachment.FileAttachment> fileAttachment { get; set; }
        public string fileattachmentsJson { get; set; }
        public BuzzPostCommentFileAttachments()
        {
            fileAttachment = new List<FileAttachment.FileAttachment>();
        }
    }
    public class BuzzPostUserComment
    {
        public int userId{ get; set; }
        public string fullName { get; set; }
        public int commentType  { get; set; }
        public System.DateTime commentedOn { get; set; }
    }
}