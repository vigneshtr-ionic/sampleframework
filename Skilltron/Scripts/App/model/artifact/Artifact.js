Utils.namespace("Skilltron.model");

Skilltron.model.ArtifactModule = (function (parentClass) {
    var ArtifactModuleClass = function (artifactData) {
        artifactData = artifactData || {};
        artifactData.moduleType = Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT;
        parentClass.call(this, artifactData);
        this.skills = artifactData.skills || [];
        this.artifactType = artifactData.artifactType || "";
        this.isEnrolledAlready = artifactData.isEnrolledAlready;
        this.htmlContent = artifactData.htmlContent;
        this.summary = artifactData.summary;
        this.videoId = artifactData.videoId;
        this.source = artifactData.source;
        this.tags = artifactData.tags || [];
        this.shareLink = artifactData.shareLink;
        this.duration = artifactData.duration || 0;
        this.contentLength = artifactData.contentLength;
        this.publishedOn = artifactData.publishedOn;
        this.estimatedDurationInSecs = artifactData.estimatedDurationInSecs;
        this.playerUrl = artifactData.playerUrl;
        this.content = artifactData.content;
        this.sourceUrl = artifactData.sourceUrl;
        this.enrolledOn = artifactData.enrolledOn;
        this.disprzSkillId = artifactData.disprzSkillId || 0;
        this.timeSpent = artifactData.timeSpent || 0;
        this.lastPlayedDuration = artifactData.lastPlayedDuration || 0;
    };

    Utils.extendClass(parentClass, ArtifactModuleClass);
    Utils.extend(ArtifactModuleClass.prototype, {
        isMappedToSkills: function(){
            return this.skills.length > 0;
        },
        getArtifactUrl: function(){
            return this.enrollmentUrl;
        },
        getArtifactSourceUrl: function(){
            return this.sourceUrl;
        },
        getPosterImage: function () {
            return this.getModuleImageUrl();
        },
        getShareUrl: function(viewSource, toUpdateWhatsNew, canIncludeSkillId, canIncludeDisprzSkillId){
            if(!!this.shareLink){
                return this.shareLink;
            }
            var skillId = canIncludeSkillId ? this.skillId : 0;
            var disprzSkillId = canIncludeDisprzSkillId ? this.disprzSkillId : 0;
            return ArtifactModuleClass.getShareUrl(this.moduleId, this.artifactType, this.name, viewSource, toUpdateWhatsNew, skillId, disprzSkillId)
        },
        isArticle: function(){
            return this.artifactType === "article";
        },
        isVideo: function(){
            return this.artifactType === "video";
        },
        isPodcast: function(){
            return this.artifactType === "podcast";
        },
        getArtifactType: function(){
            return this.artifactType;
        },
        getArtifactDurationInSeconds: function(){
            if(!!this.estimatedDurationInSecs){
                return this.estimatedDurationInSecs;
            }
            if(this.isArticle()){
                //Average Reading speed is ~ 200 Words Per Minute
                return this.contentLength * 60 / 200;
            }else{
                return this.duration;
            }
        },
        getArtifactDurationInMinutes: function(){
            return Math.ceil(this.getArtifactDurationInSeconds() / 60);
        }
    });

    // Static Method

    ArtifactModuleClass.getShareUrl = function(id, type, name, viewSource, toUpdateWhatsNew, skillId, disprzSkillId){
        viewSource = viewSource || Skilltron.model.Artifact.ViewSource.LINK;
        var metaData = {
            "moduleId": id,
            "artifactType": type,
            "name": name,
            "skillId": skillId,
            "disprzSkillId": disprzSkillId,
            "toUpdateWhatsNew": !!toUpdateWhatsNew
        };
        var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(metaData);
        return "{0}#!/l/artifact/{1}/{2}".format(window.location.href.replace(window.location.hash, ''), meta, viewSource);
    }

    ArtifactModuleClass.getArtifactModuleData = function (artifact) {
        var _getArtifactContentHighlights = function(highlights){
            highlights = highlights || {};
            var lines = [];
            var shingles = ['.four_words', '.three_words', '.two_words', ''];
            var fields = ['description', 'content', 'tags'];
            fields.forEach(function(field) {
                if(lines.length > 3){ return; }
                shingles.forEach( function(shingle) {
                    if(lines.length > 3){ return; }
                    var lookUpKey = "{0}{0}".format(field, shingle);
                    if (highlights.hasOwnProperty(lookUpKey) && highlights[lookUpKey].length > 0) {
                        lines = lines.concat(highlights[lookUpKey]);
                    }
                })
            })
            if(lines.length > 0){
                return lines.join('...');
            }
            return;
        }

        var _getFullHighlights = function(highlights){
            highlights = highlights || [];
            var span = document.createElement('span');
            return highlights.find(function(h) {
                span.innerHTML = h;
                var entireText = span.innerText.toLowerCase().replace(/\s+?/, '');
                var highlightedText = Array.prototype.slice.call(span.children).reduce(function(hText, node){
                    return hText += node.innerText;
                }, '').toLowerCase().replace(/\s+?/, '');
                return entireText === highlightedText;
            });
        }

        var _getEnrollmentUrl = function (artifactData) {
            var enrollmentUrl = artifactData.url;
            if (artifactData.type === "video") {
                enrollmentUrl = "https://www.youtube.com/watch?v={0}".format(artifact.video_id);
            }
            return enrollmentUrl;
        }

        return new ArtifactModuleClass({
            moduleId: artifact.id,
            name: artifact.title,
            description: artifact.description || artifact.summary,
            moduleImageUrl: artifact.image_url,
            enrollmentUrl: _getEnrollmentUrl(artifact),
            rating: artifact.rating || -1,
            moduleTypeImageUrl: artifact.sourceImageUrl,
            skills: artifact.skills,
            skillName: (artifact.skills || [])[0],
            artifactType: artifact.type,
            isEnrolledAlready: artifact.isEnrolled,
            isComplete: artifact.isCompleted,
            completedOn: artifact.completedOn,
            completionPercentage: artifact.completionPercentage,
            htmlContent: artifact.content_raw,
            highlights: {
                module_name: ((artifact.highlight || {})['title'] || [])[0],
                // skill_name : _getFullHighlights((artifact.highlight || {})['skills'] || []),
                module_description: _getArtifactContentHighlights(artifact.highlight)
            },
            summary: artifact.summary,
            videoId: artifact.video_id,
            source: artifact.source,
            tags: artifact.tags,
            skillId: artifact.clientSkillId,
            shareLink: artifact.shareLink,
            duration: artifact.duration,
            contentLength: artifact.content_length,
            publishedOn: artifact.published_date,
            estimatedDurationInSecs: artifact.estimatedDurationInSecs,
            playerUrl: artifact.playerUrl,
            moocCourseProviderName: artifact.sourceDisplayName,
            content: artifact.content,
            disprzSkillId: (artifact.disprz_skill_ids || [])[0],
            sourceUrl: artifact.sourceUrl || _getEnrollmentUrl(artifact),
            enrolledOn: artifact.enrolledOn || "",
            enrolledUsers: artifact.enrolledUsers ||0,
            timeSpent: artifact.timeSpent || 0,
            lastPlayedDuration: artifact.lastPlayedDuration || 0
        });
    };

    // Static Method
    
    return ArtifactModuleClass;
})(Skilltron.model.skill.LearnerSkillModule);

module.exports = Skilltron.model.ArtifactModule;
