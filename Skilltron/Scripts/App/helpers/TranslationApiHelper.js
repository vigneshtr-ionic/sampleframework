import { AMAZON_POLLY_ADDITIONAL_LANGUAGES, AMAZON_POLLY_LANGUAGE_OPTIONS } from "../data/autoTranslate/AmazonPollyLanguageOptions";
import { AZURE_ADDITIONAL_LANGUAGES, AZURE_LANGUAGE_OPTIONS } from "../data/autoTranslate/AzureLanguageOptions";
import { 
    GOOGLE_LANGUAGE_CODES_FOR_SKILLTRON, 
    AZURE_LANGUAGE_CODES_FOR_SPEECH, 
    AZURE_VOICE_ID_FOR_LANGUAGE_CODE, 
    SKILLTRON_LANGUAGE_CODE_FOR_AZURE, 
    TEXT_TO_SPEECH_SERVICE_PROVIDER, 
    AMAZON_POLLY_LANGUAGE_CODES_FOR_SPEECH, 
    AMAZON_POLLY_VOICE_ID_FOR_LANGUAGE_CODE 
} from "../data/autoTranslate/LanguageOptions";

class TranslationApiHelper {

    static translateContent = (
        translationStrings,
        sourceLanguage,
        targetLanguage,
        onComplete,
        onProgress
      ) => {
        let content =[...new Set(translationStrings)].filter(str=> str.trim());
        let validContent = this.getValidContent([...content]),promiseList = [],abortList = [];
        validContent.forEach((currentContent,i) => {
            const data = {
              content: currentContent,
              source_lang: sourceLanguage,
              targ_lang: targetLanguage
            };
            let apiCall =  new Promise((resolve, reject) => {
                let getTranslatedContent = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/translation"),
                    parameterString: JSON.stringify(data),
                    headers: [{
                        name: "Access-Token",
                        value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                    }],
                    callType: Heuristix.AjaxCaller.MethodTypes.POST,
                    callback: resolve
                });
                getTranslatedContent.submitRequest();
                abortList.push(() => {getTranslatedContent.abortRequest()});
            })
            .then((data)=>{
                onProgress(validContent.length)
                return data;
            })
            promiseList.push(apiCall)
        });
        Promise.all(promiseList).then((data)=>{
            let result;
            if(data && data[0] === '""'){
                result = content.reduce((intialValue, currentValue)=>({...intialValue,[currentValue]:currentValue}),{});
            }
            else{
                result = data.reduce((intialValue, currentValue)=>({...intialValue,...(JSON.parse(`${JSON.parse(currentValue)}`))}),{});
            }
            onComplete(result)
        });
        return abortList;
    };    

    static getValidContent(content){
        const LIMIT = 5000; // https://cloud.google.com/translate/quotas
        let charCount = 0, result =[];
        for(let i=0; i<content.length;i++){
            charCount += content[i].length;
            if(charCount >= LIMIT){
                result.push(content.splice(0,i));
                i=0;
                charCount=0;
            }
        }
        result.push(content);
        return result;
    } 

    static getTranslationLanguageCode = languageCode => {
        return GOOGLE_LANGUAGE_CODES_FOR_SKILLTRON.hasOwnProperty(languageCode)
          ? GOOGLE_LANGUAGE_CODES_FOR_SKILLTRON[languageCode]
          : languageCode;
    };

    static getTranslationLanguageCodeForSkilltron = languageCode => {
        return Object.keys(GOOGLE_LANGUAGE_CODES_FOR_SKILLTRON).find(lang => (
            GOOGLE_LANGUAGE_CODES_FOR_SKILLTRON[lang] == languageCode)) || languageCode;
    };
    
    static getTranslationLanguageCodeForSpeech = (languageCode, speechServiceProvider) => {
        const langCodeObj = this.getLangCodeObjBySpeechProvider(AZURE_LANGUAGE_CODES_FOR_SPEECH, AMAZON_POLLY_LANGUAGE_CODES_FOR_SPEECH, speechServiceProvider);
        return langCodeObj.hasOwnProperty(languageCode)
        ? langCodeObj[languageCode]
        : languageCode;
    };

    static getTranslationVoiceIdForSpeech = (languageCode, speechServiceProvider) => {
        const langCodeObj = this.getLangCodeObjBySpeechProvider(AZURE_VOICE_ID_FOR_LANGUAGE_CODE, AMAZON_POLLY_VOICE_ID_FOR_LANGUAGE_CODE, speechServiceProvider);
        return langCodeObj.hasOwnProperty(languageCode)
        ? langCodeObj[languageCode]
        : langCodeObj["en"];
    }

    static getSkilltronLangCodeForAzure = langCode => {
        return SKILLTRON_LANGUAGE_CODE_FOR_AZURE.hasOwnProperty(langCode)
        ? SKILLTRON_LANGUAGE_CODE_FOR_AZURE[langCode]
        : langCode;
    }

    static getLangCodeObjBySpeechProvider = (azureObj, amazonPollyObj, speechServiceProvider) => {
        if (speechServiceProvider == TEXT_TO_SPEECH_SERVICE_PROVIDER.AZURE_SPEECH_SERVICE) {
            return azureObj;
        }
        return amazonPollyObj;
    }

    static getLanguageOptions = (user) => {
        const speechServiceProvider = user.getTextToSpeechProvider();
        if (speechServiceProvider == TEXT_TO_SPEECH_SERVICE_PROVIDER.AZURE_SPEECH_SERVICE) {
            return [AZURE_LANGUAGE_OPTIONS, AZURE_ADDITIONAL_LANGUAGES];
        }
        return [AMAZON_POLLY_LANGUAGE_OPTIONS, AMAZON_POLLY_ADDITIONAL_LANGUAGES];
    }
    
    static findLangCodeIsSpeechSupported = (speechServiceProvider, langCode) => {
        let languageList = Object.keys(AMAZON_POLLY_LANGUAGE_CODES_FOR_SPEECH) || [];
        switch (speechServiceProvider) {
            case TEXT_TO_SPEECH_SERVICE_PROVIDER.AMAZON_POLLY:
                languageList = Object.keys(AMAZON_POLLY_LANGUAGE_CODES_FOR_SPEECH);
                break;
            case TEXT_TO_SPEECH_SERVICE_PROVIDER.AZURE_SPEECH_SERVICE:
                languageList = Object.keys(AZURE_LANGUAGE_CODES_FOR_SPEECH);
                break;
        }
        return languageList.includes(langCode);
    }

    static getAvailableLanguages =  (languageOptions, user) => {
        let availableLanguages = languageOptions.map(lang => lang?.languageCode)
        let contentLanguages = user.getAllowedContentLanguages();
        if (contentLanguages.length > 0) {
            var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
            var options = [];
            contentLanguages.forEach(function (language) {
                var languageOption = contentLanguageOptions.find(function (lang) {
                    return lang.lang === language;
                });
                if (languageOption) {
                    options.push(language);
                }
            });
            availableLanguages = options
        }
        return availableLanguages;
    }
    
    static getTranslationStringsForFlashCard = (flashCard) => {
        let content = [];
        flashCard?.flashcardPages?.map(page => {
            page?.pageItems?.forEach(item => {
                if (item?.itemContent?.htmlContent) {
                    let extractedTexts = this.extractTextNodes(item.itemContent.htmlContent);
                    content.push(...extractedTexts);
                } else if (item?.itemContent?.text) {
                    content.push(item.itemContent.text);
                }
            })
            if (page?.pageMetaData?.questionConfig?.explanation) {
                let extractedTexts = this.extractTextNodes(page?.pageMetaData?.questionConfig?.explanation);
                content.push(...extractedTexts);  
            }
        })
        return content;
    };

    static getMediaFileFromUrl = (url, mediaResource) => {
        const regExp = /(?:\.([^.]+))?$/;
        const type = regExp.exec(mediaResource);
        const name = type.length > 0 ? `sample.${type[1]}` : "";
        return new Promise(resolve => {
            fetch(url)
                .then(res => res.blob())
                .then(blob => {
                    const file = new File([blob], name, blob);
                    resolve(file)
                })
        })
    }

    static translatePagesForFlashCard = (pageObject, state, isCreationOrEmpty, translatedTexts, activity, langCode, pageIndex, user) => {
        return new Promise((res) => {  
            const currentEditVersion = this.getCurrentEditVersionForFlashcard(state.flashActivity);
            if ((pageObject?.pageMetaData?.questionConfig?.explanation || pageObject?.pageMetaData?.backgroundUrl) && (pageObject.isNew || isCreationOrEmpty || state.isFromTranslate)) {
                if (pageObject?.pageMetaData?.backgroundUrl) {
                    new Promise(resolve => {
                        this.translateTypeBackgroundImage(pageObject, resolve, activity, pageIndex, state);
                    }).then(data => {
                        pageObject = data;
                    })
                }
                if (pageObject?.pageMetaData?.questionConfig?.explanation ) {
                    let questionConfig = {...pageObject?.pageMetaData?.questionConfig};
                    let content = isCreationOrEmpty ? this.applyTranslations(questionConfig.explanation, translatedTexts) : questionConfig.explanation;
                    pageObject.pageMetaData = {
                        ...pageObject.pageMetaData,
                        questionConfig: {
                            ...pageObject.pageMetaData.questionConfig,
                            explanation: content
                        }
                    }
                }
            }
            new Promise(resolve => {
                this.translatePageItemsForFlashcard(pageObject, isCreationOrEmpty, translatedTexts, activity, state, currentEditVersion, resolve, langCode, pageIndex, user)
            }).then((pageObjectToSave) => {
                res(pageObjectToSave);
            })
        })
    }

    static translateTypeText = (pageObject, itemContent, translatedTexts, metaData, currentEditVersion, index, isNew) => {
        if (itemContent?.htmlContent) {
            const metaEditVersion = metaData?.editVersion;
            const metaExplanationVersion = metaData?.explanationEditVersion;
            if(isNew)
            {
                itemContent.htmlContent = this.applyTranslations(itemContent.htmlContent, translatedTexts);
            }
            pageObject.pageItems[index].itemMetaData = JSON.stringify({
                ...metaData,
                editVersion: (!isNew && metaEditVersion && metaEditVersion != currentEditVersion) ? metaEditVersion : currentEditVersion,
                explanationEditVersion: (!isNew && metaExplanationVersion && metaExplanationVersion != currentEditVersion) ? metaExplanationVersion : currentEditVersion
            });
            pageObject.pageItems[index].itemContent = JSON.stringify({
                ...itemContent,
                htmlContent: itemContent.htmlContent,
                isVertical: itemContent.isVertical
            })
        }
        return pageObject;
    }

    static translateTypeBackgroundImage = async (pageObject, resolve, activity, pageIndex, state) => {
        const statePage = state.flashActivity.flashcardPages[pageIndex];
        const consumableBackgroundUrl = statePage?.pageMetaData?.consumableBackgroundUrl || pageObject?.pageMetaData?.consumableBackgroundUrl;
        const backgroundUrl = statePage?.pageMetaData?.backgroundUrl || pageObject?.pageMetaData?.backgroundUrl;
        let imageFile = await this.getMediaFileFromUrl(consumableBackgroundUrl, backgroundUrl);
        if (imageFile) {
            const imageUrl = await this.getMediaUrlForFlashCard(imageFile, activity);
            pageObject.pageMetaData.consumableBackgroundUrl = imageUrl?.consumableUrl;
            pageObject.pageMetaData.backgroundUrl = imageUrl?.url;
        }
        resolve(pageObject);
    }

    static translateTypeImage = async (pageObject, itemContent, pageItem, activity, state, index, pageIndex) => {
        const stateItem = state.flashActivity.flashcardPages[pageIndex].pageItems[index];
        let imageFile = await this.getMediaFileFromUrl(stateItem?.consumableMediaResourceUrl || pageItem?.consumableMediaResourceUrl, stateItem?.itemMediaResource || pageItem?.itemMediaResource);
        if (imageFile) {
            const imageUrl = await this.getMediaUrlForFlashCard(imageFile, activity);
            pageObject.pageItems[index].consumableMediaResourceUrl = imageUrl?.consumableUrl;
            pageObject.pageItems[index].itemMediaResource = imageUrl?.url;
            itemContent.primaryImage = {
                consumableUrl: imageUrl?.consumableUrl,
                url: imageUrl?.url
            };
            pageObject.pageItems[index].itemContent = JSON.stringify({
                ...itemContent,
                htmlContent: itemContent.primaryImage
            });
        }
        return pageObject;
    }

    static translateTypeVideo = async (pageObject, itemContent, pageItem, activity, state, index, pageIndex) => {
        const stateItem = state.flashActivity.flashcardPages[pageIndex].pageItems[index];
        let videoFile = await this.getMediaFileFromUrl(stateItem?.consumableMediaResourceUrl || pageItem?.consumableMediaResourceUrl, stateItem?.itemMediaResource || pageItem?.itemMediaResource);
        if (videoFile) {
            const videoUrl = await this.getMediaUrlForFlashCard(videoFile, activity);
            pageObject.pageItems[index].consumableMediaResourceUrl = videoUrl?.consumableUrl;
            pageObject.pageItems[index].itemMediaResource = videoUrl?.url;
            pageObject.pageItems[index].itemContent = JSON.stringify({
                ...itemContent,
                thumbnailConsumableUrl: videoUrl?.thumbnailConsumableUrl,
                thumbnailUrl: videoUrl?.thumbnailUrl,
                consumableUrl: videoUrl?.consumableUrl,
                url: videoUrl?.url
            })
        }
        return pageObject;
    }

    static translateTypeAudio = async (pageObject, itemContent, activity, index, langCode, translatedTexts, pageItem, state, pageIndex, user) => {
        const speechServiceProvider = user.getTextToSpeechProvider();
        const isLanguageSupportedForSpeech = this.findLangCodeIsSpeechSupported(speechServiceProvider, langCode);
        if (itemContent?.text && isLanguageSupportedForSpeech) {
            return await this.translateTextToSpeechAudios(pageObject, itemContent, activity, index, langCode, translatedTexts, pageItem, state, pageIndex, speechServiceProvider);
        }
        return await this.setUrlForManuallyUploadedAudios(pageObject, itemContent, activity, index, pageItem, state, pageIndex);        
    }

    static translateTextToSpeechAudios = async (pageObject, itemContent, activity, index, langCode, translatedTexts, pageItem, state, pageIndex, speechServiceProvider) => {
        const audioFile = await this.generatePageObjectFromSpeech(itemContent, langCode, activity.activityId, translatedTexts, speechServiceProvider);
        if (audioFile) {
            const audioDuration = await this.getAudioDurationForItemContent(audioFile?.consumableUrl);
            pageObject.pageItems[index].consumableMediaResourceUrl = audioFile?.consumableUrl;
            pageObject.pageItems[index].itemMediaResource = audioFile?.url;
            pageObject.pageItems[index].itemContent = JSON.stringify({
                ...itemContent,
                duration: audioDuration, 
                languageCode: langCode,
                text: translatedTexts[itemContent?.text] || itemContent?.text,
                voiceId: this.getTranslationVoiceIdForSpeech(langCode, speechServiceProvider),
            })
            return pageObject;
        }
        return this.setUrlForManuallyUploadedAudios(pageObject, itemContent, activity, index, pageItem, state, pageIndex)
    }

    static setUrlForManuallyUploadedAudios = async (pageObject, itemContent, activity, index, pageItem, state, pageIndex) => {
        const stateItem = state.flashActivity.flashcardPages[pageIndex].pageItems[index];
        let audioFile = state.uploadedFiles[pageItem?.itemMediaResource];
        if (!audioFile) {
            audioFile = await this.getMediaFileFromUrl(stateItem?.consumableMediaResourceUrl || pageItem?.consumableMediaResourceUrl, stateItem?.itemMediaResource || pageItem?.itemMediaResource);
        }
        if (audioFile) {
            const audioUrl = await this.getMediaUrlForFlashCard(audioFile, activity);
            pageObject.pageItems[index].consumableMediaResourceUrl = audioUrl?.consumableUrl;
            pageObject.pageItems[index].itemMediaResource = audioUrl?.url;
            pageObject.pageItems[index].itemContent = JSON.stringify({
                ...itemContent,
                ...(stateItem) && (stateItem?.itemContent)
            })
        }
        return pageObject;
    }

    static translatePageItemsForFlashcard = async (pageObject, isCreationOrEmpty, translatedTexts, activity, state, currentEditVersion, resolve, langCode, pageIndex, user) => { 
        const pageItemType = Skilltron.model.flashcard.FlashcardPageItem.TYPE;       
        for (let [index, pageItem] of pageObject.pageItems.entries()) {
            if (pageItem.isNew || isCreationOrEmpty || state.isFromTranslate) {
                let itemContent = typeof pageItem?.itemContent == 'object' ? {...pageItem?.itemContent} : {...JSON.parse(pageItem?.itemContent)};
                let metaData = typeof pageItem?.itemMetaData == "object" ? {...pageItem?.itemMetaData} : {...JSON.parse(pageItem?.itemMetaData)};
                switch(pageItem.itemType) {
                    case pageItemType.TEXT:
                        pageObject = await this.translateTypeText(pageObject, itemContent, translatedTexts, metaData, currentEditVersion, index, (pageItem.isNew || isCreationOrEmpty));
                        break;
                    case pageItemType.IMAGE:
                        pageObject = await this.translateTypeImage(pageObject, itemContent, pageItem, activity, state, index, pageIndex);
                        break;
                    case pageItemType.VIDEO:
                        pageObject = await this.translateTypeVideo(pageObject, itemContent, pageItem, activity, state, index, pageIndex);
                        break;
                    case pageItemType.AUDIO:
                        pageObject = await this.translateTypeAudio(pageObject, itemContent, activity, index, langCode, translatedTexts, pageItem, state, pageIndex, user);
                        break;
                    default:
                        pageObject.pageItems[index].itemContent = JSON.stringify({
                            ...itemContent
                        })
                }
            }
        }
        resolve(pageObject);
    }

    static getAudioDurationForItemContent = (url) => {
        return new Promise(resolve => {
            let audio = document.createElement("audio");
            audio.src = url;
            audio.preload = 'metadata';
            audio.onloadedmetadata = () => {
                resolve(audio?.duration);
            }
        })
    }

    static getMediaUrlForFlashCard = async (file, activity) => {
        let uploadResponse = await this.uploadFlashCardMedia(file, activity.activityId);
        let url = uploadResponse && JSON.parse(JSON.parse(uploadResponse));
        return url;
    }

    static uploadFlashCardMedia = (files, activityId) => {  
        return new Promise(resolve => {
            var fileUploadOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/uploadFlashCardMedia"),
                headers: [{name: "FlashCardActivityId", value: activityId}],
                fileObj: files,
                multipleFiles: files?.length > 0 ? true : false,
                callback: function (uploadResponse) {
                    uploadResponse = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse
                    resolve(uploadResponse);
                }
            });
            fileUploadOperation.submitRequest();
        });
    }

    static setConflictedDataWithNewTexts = (langCode, activityData, getFlashcard = false, state, props, getActivityFlashCardPages) => {
        const { translatedContent, flashActivity, conflictTranslatedData, flashActivityMirror, selectedFromLanguage, isFromTranslate } = state;
        const isFromCurrentLang = selectedFromLanguage?.value == props.activity.contentLanguage;
        let currentActivity = this.getCurrentActivityForConflict(state, props, isFromCurrentLang);
        const {isFlashCardDeletedOrAdded, _, isNewPageItemAdded} = this.getIsNewPageAddedOrDeletedForFlashCard(activityData, flashActivity);
        const isManuallyEdited = this.findIsActivityManuallyEdited(flashActivity, activityData);
        const currentVersion = this.getCurrentEditVersionForFlashcard(flashActivity);
        const isCardEdited = this.isItemContentModified(flashActivity, flashActivityMirror);
        if ((isManuallyEdited || isCardEdited || !isFromCurrentLang || isFromTranslate) && isFromTranslate) {
            if (isFlashCardDeletedOrAdded && getFlashcard && flashActivity.flashcardPages.length != activityData.flashcardPages.length && isFromCurrentLang) {
                activityData.flashcardPages = getActivityFlashCardPages(activityData, false, isNewPageItemAdded);
            }
            currentActivity.flashcardPages.map((page) => {
                let dataPage = activityData?.flashcardPages.find(cardPage => !cardPage.isNew && cardPage.pageSequence == page.pageSequence);
                const pageMetaData = page?.pageMetaData;
                if (pageMetaData?.isQuizTemplate && pageMetaData.questionConfig.explanation != "") {
                    let stateExplnation = this.getInnerTextFromHtml(pageMetaData?.questionConfig?.explanation);
                    let dataExplanation = this.getInnerTextFromHtml(dataPage?.pageMetaData?.questionConfig?.explanation);
                    const explanationVersion = dataPage?.pageItems?.find(item => item?.itemMetaData?.explanationEditVersion)?.itemMetaData?.explanationEditVersion || "";
                    const isApproved = this.getIsConflictApproved(conflictTranslatedData, langCode, stateExplnation, translatedContent);
                    if (isApproved || (currentVersion == explanationVersion)) {
                        let expHtmlContent = this.applyTranslations(pageMetaData?.questionConfig?.explanation, translatedContent[langCode]);
                        dataPage?.pageItems?.forEach(item => {
                            item.itemMetaData.explanationEditVersion = currentVersion
                        })
                        dataPage.pageMetaData.questionConfig.explanation = expHtmlContent;
                    }
                }
                page.pageItems?.map((pageItem, itemIndex) => {
                    const stateItemMetaData = pageItem?.itemMetaData || {};
                    const dataItemMetaData = dataPage?.pageItems[itemIndex]?.itemMetaData || {};
                    if (page.pageItems.length == dataPage?.pageItems.length && pageItem?.itemContent?.htmlContent && !pageItem.isNew) {
                        let dataPageItem = dataPage?.pageItems[itemIndex];
                        const stateInnerText = this.getInnerTextFromHtml(pageItem.itemContent.htmlContent);
                        const isApproved = this.getIsConflictApproved(conflictTranslatedData, langCode, stateInnerText, translatedContent);
                        if (isApproved || (currentVersion == dataItemMetaData?.editVersion)) {
                            let htmlContent = this.applyTranslations(pageItem?.itemContent.htmlContent, translatedContent[langCode]);
                            dataPageItem.itemMetaData.editVersion = currentVersion;
                            dataPageItem.itemContent = {
                                ...dataPageItem.itemContent,
                                htmlContent: htmlContent
                            };
                        }
                    }
                })
            })
        }
        return activityData;
    }

    static generatePageObjectFromSpeech = (itemContent, langCode, activityId, translatedTexts, speechServiceProvider) => {
        return new Promise((resolve, reject) => {
            this.generateSpeechOperation(translatedTexts[itemContent?.text] || itemContent?.text, langCode, speechServiceProvider).then((form) => {
                if (form) {
                    this.saveAudioForFlashcard(activityId, form).then((response) => {                
                        resolve(response)
                    })         
                } else {
                    resolve(false);
                }
            });
        })
    }

    static generateSpeechOperation = (text, languageCode, speechServiceProvider) => {
        return new Promise((resolve) => {
            let generateSpeech = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/convertToAudio"),
                parameterString: JSON.stringify({
                    text: this.getSSML(text, speechServiceProvider),
                    voiceId: this.getTranslationVoiceIdForSpeech(languageCode, speechServiceProvider),
                    languageCode: this.getTranslationLanguageCodeForSpeech(languageCode, speechServiceProvider),
                    providerType: speechServiceProvider
                }),
                callback: (data) => {
                    if (data?.byteLength > 0) {
                        const blob = new Blob([data], {type: 'audio/mpeg'}),
                            url = URL.createObjectURL(blob),
                            filename = generateSpeech.getResponseHeader('Content-Disposition').match('.*filename=([^;]*)')[1];
                        const form = new File([blob], filename);
                        resolve(form);
                    } else {
                        resolve(false);
                    }
                }
            });
            generateSpeech.submitRequest({responseType: 'arraybuffer'});
        })
    }

    static saveAudioForFlashcard = (activityId, form) => {
        return new Promise((resolve) => {
            let fileUploadOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/uploadFlashCardMedia"),
                headers:[{ name: "FlashCardActivityId", value: activityId }],
                fileObj: form,
                callback: (uploadResponse) => {
                    const resultString = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                    const result = JSON.parse(JSON.parse(resultString));
                    resolve(result);
                }
            });
            fileUploadOperation.submitRequest();
        })
    }

    static getSSML = (text, speechServiceProvider) => {
        const ssmlReservedKeysReplacedString = this.replacessmlReservedKeys(text);
        return this.getTextForSpeechConversion(ssmlReservedKeysReplacedString, speechServiceProvider);
    }

    static getTextForSpeechConversion = (string, provider) => {
        const amazonPollyText = '<speak><break time="1s"/>{0}</speak>'.format(string);
        if (provider == TEXT_TO_SPEECH_SERVICE_PROVIDER.AZURE_SPEECH_SERVICE) {
            return string;
        }
        return amazonPollyText;
    }

    static replacessmlReservedKeys = (text) => {
        text = text.replace(/"/g,"&quot;").replace(/&/g,"&amp;").replace(/'/g,"&apos;").replace(/</g,"&lt;").replace(/>/g,"&gt;");
        return text;
    }

    static extractTextNodes = (htmlContent) => {
        const temp = document.createElement('div');
        temp.innerHTML = htmlContent;
        const texts = [];
        const stack = [temp];
        
        while (stack.length > 0) {
            const node = stack.pop();
            
            for (let i = node.childNodes.length - 1; i >= 0; i--) {
                const child = node.childNodes[i];
                
                if (child.nodeType === Node.TEXT_NODE) {
                    const value = child.nodeValue.trim();
                    if (value) {
                        texts.push(value);
                    }
                } else if (child.nodeType === Node.ELEMENT_NODE) {
                    stack.push(child);
                }
            }
        }
        
        return texts;
    }

    static applyTranslations = (originalHtml, translatedTexts) => {
        const temp = document.createElement('div');
        temp.innerHTML = originalHtml;
        const stack = [temp];

        while (stack.length > 0) {
            const node = stack.pop();

            for (let i = node.childNodes.length - 1; i >= 0; i--) {
                const child = node.childNodes[i];

                if (child.nodeType === Node.TEXT_NODE) {
                    const originalText = child.nodeValue;
                    const trimmed = originalText?.trim();

                    if (trimmed) {
                        const leadingSpaces = originalText.match(/^\s*/)?.[0] ?? '';
                        const trailingSpaces = originalText.match(/\s*$/)?.[0] ?? '';
                        const translated = translatedTexts[trimmed];

                        if (translated) {
                            child.nodeValue = `${leadingSpaces}${translated}${trailingSpaces}`;
                        }
                    }
                } else if (child.nodeType === Node.ELEMENT_NODE) {
                    stack.push(child);
                }
            }
        }

        return temp.innerHTML;
    }

    static getInnerTextFromHtml = (htmlContent) => {
        if (htmlContent) {
            let parser = new DOMParser();
            let doc = parser.parseFromString(htmlContent, 'text/html');
            return doc?.body?.innerText; 
        }  
        return "";
    }

    static getHtmlString = (htmlContent, translatedTexts) => {
        let temp = document.createElement('div');
        temp.innerHTML = htmlContent;
	    let htmlObject = temp.firstChild;
        let text = '';
        for (let i = 0; i < temp.childElementCount; i++) {
            text += temp.childNodes[i].innerText;
        }
        htmlObject.innerText = translatedTexts[text] || text;
        return htmlObject.outerHTML;
    }

    static isPageAddedOrDeleted = (oldActivity, currentActivity) => {
        return oldActivity.flashcardPages.length != currentActivity.flashcardPages.length
    }

    static isNewPageItemAdded = (currentActivity) => {
        return currentActivity.flashcardPages.some(page => {
            return page.pageItems.some(item => item.isNew);
        })
    }

    static isExsitingPageItemDeleted = (currentActivity, oldActivity) => {
        let isDeleted = false;
        oldActivity?.flashcardPages?.forEach(oldPage => {
            let newPage = currentActivity.flashcardPages.find(page => page.pageId == oldPage.pageId);
            if (newPage?.pageItems.length != oldPage.pageItems.length) {
                isDeleted = isDeleted || true;
            }
        })
        return isDeleted;
    }

    static isItemContentModified = (currentActivity, oldActivity) => {
        let isModified = false;
        oldActivity?.flashcardPages?.forEach(oldPage => {
            let currentPage = currentActivity.flashcardPages.find(page => page.pageId == oldPage.pageId);
            if (currentPage && oldPage?.pageMetaData?.questionConfig) {
                let currentExplanation = this.getInnerTextFromHtml(currentPage?.pageMetaData?.questionConfig?.explanation);
                let oldExplanation = this.getInnerTextFromHtml(oldPage?.pageMetaData?.questionConfig?.explanation);
                if (currentExplanation != oldExplanation) {
                    isModified = isModified || true;
                }
            }
            !isModified && oldPage?.pageItems?.forEach(item => {
                let currentItem = currentPage?.pageItems?.find(pageItem => pageItem.pageItemId == item.pageItemId);
                if (currentItem && currentItem?.itemContent?.htmlContent && item?.itemContent?.htmlContent) {
                    let currentText = this.getInnerTextFromHtml(currentItem.itemContent.htmlContent);
                    let oldText = this.getInnerTextFromHtml(item.itemContent.htmlContent)
                    if (currentText != oldText) {
                        isModified = isModified || true;
                    }
                }
            })
        })
        return isModified;
    }

    static getIsNewPageAddedOrDeletedForFlashCard = (oldActivity, currentActivity) => {
        const isPageAddedOrDeleted = this.isPageAddedOrDeleted(oldActivity, currentActivity);
        const isNewPageItemAdded = this.isNewPageItemAdded(currentActivity);
        const isExistingPageItemDeleted = !isPageAddedOrDeleted && !isNewPageItemAdded && this.isExsitingPageItemDeleted(currentActivity, oldActivity);
        const isFlashCardEdited = this.isItemContentModified(currentActivity, oldActivity);
        const isFlashCardPageMoved = this.isFlascardPageMoved(currentActivity, oldActivity);
        const isFlashCardDeletedOrAdded = isPageAddedOrDeleted || isNewPageItemAdded || isExistingPageItemDeleted;
        return {isFlashCardDeletedOrAdded, isFlashCardEdited, isNewPageItemAdded, isFlashCardPageMoved};
    }

    static isFlascardPageMoved = (oldActivity, currentActivity) => {
        let isMoved = false;
        oldActivity.flashcardPages.forEach((mirrorPage, mirrorIndex) => {
            let movedIndex = currentActivity.flashcardPages.findIndex(page => page.pageId == mirrorPage.pageId);
            if (movedIndex != mirrorIndex) {
                isMoved = isMoved || true;
            }
        })
        return isMoved;
    }

    static getIsConflictApproved = (conflictData, langCode, text, translatedContent) => {
        return conflictData.some(conData => {
            if (conData.lang == langCode) {
                return conData.fields.some(field => field.approve && field.newValue == translatedContent[langCode][text]);
            }
            return false;
        })
    }

    static getCurrentActivityForConflict = (state, props, isFromCurrentLang, isPages = false) => {
        const { flashActivity, selectedFromLangActivity, selectedFromLanguage} = state;
        if (isFromCurrentLang) {
            return isPages ? flashActivity?.flashcardPages : flashActivity;
        } else {
            const activityContent = props.activities.find(activity => activity.contentLanguage == selectedFromLanguage?.value && props.activity.groupId == activity.groupId);
            const activity = selectedFromLangActivity.find(activity => activity.activityId == activityContent.activityId);
            return isPages ? activity?.flashcardPages : activity;
        }
    }

    static getConflictedDataForFlashcard = (activityContent, activityData, conflictData = [], state, getActivityFlashCardPages, props) => {
        let conflictedData = [...conflictData];
        const { flashActivity, translatedContent, selectedToLanguages, isFromTranslate, selectedFromLanguage } = state;
        const langCode = activityContent.contentLanguage;
        const toLanguages = selectedToLanguages?.map(lang => lang?.value);
        const isFromCurrentLang = selectedFromLanguage?.value == props.activity.contentLanguage;
        const {isFlashCardDeletedOrAdded, _, isNewPageItemAdded} = this.getIsNewPageAddedOrDeletedForFlashCard(activityData, flashActivity);
        if ((isFlashCardDeletedOrAdded || isNewPageItemAdded) && activityContent.volume != 0 && isFromCurrentLang) {
            activityData.flashcardPages = getActivityFlashCardPages(activityData, false, (isNewPageItemAdded || isFlashCardDeletedOrAdded));
        }
        const isManuallyEdited = this.findIsActivityManuallyEdited(flashActivity, activityData);
        const currentVersion = this.getCurrentEditVersionForFlashcard(flashActivity);
        let currentActivity = this.getCurrentActivityForConflict(state, props, isFromCurrentLang);
        if (toLanguages.includes(langCode) && isFromTranslate) {
            currentActivity.flashcardPages.map((page, stateIndex) => {
                let isExistLang = conflictedData.find(field => field.lang == langCode);
                const dataPage = activityData?.flashcardPages.find(cardPage => !cardPage.isNew && cardPage.pageSequence == page.pageSequence);
                const pageMetaData = page?.pageMetaData;
                if (dataPage?.pageMetaData?.templateId == pageMetaData?.templateId) {
                    if (pageMetaData?.isQuizTemplate && pageMetaData.questionConfig.explanation != "" && dataPage?.pageMetaData?.questionConfig?.explanation != "" && (isManuallyEdited || isFromTranslate)) {
                        let stateExplnation = this.getInnerTextFromHtml(pageMetaData?.questionConfig?.explanation);
                        let dataExplanation = this.getInnerTextFromHtml(dataPage?.pageMetaData?.questionConfig?.explanation);
                        const explanationVersion = dataPage?.pageItems?.find(item => item?.itemMetaData?.explanationEditVersion)?.itemMetaData?.explanationEditVersion || "";
                        if (currentVersion && currentVersion != explanationVersion && dataPage) {
                            let conflictDataObject = this.getConflictedDataObject(
                                stateIndex, 
                                dataExplanation,
                                translatedContent[langCode][stateExplnation],
                                S.getLocaleText("common.explanation"),
                                langCode,
                                activityData,
                                isExistLang,
                                selectedToLanguages
                            );
                            if (isExistLang) {
                                isExistLang.fields.push(conflictDataObject)
                            } else {
                                conflictedData.push(conflictDataObject)
                            }
                            isExistLang = conflictedData.find(field => field.lang == langCode);
                        }
                    }
                    page.pageItems?.map((pageItem, itemIndex) => {
                        const dataItemMetaData = dataPage?.pageItems[itemIndex]?.itemMetaData || {};
                        if (pageItem?.itemContent?.htmlContent && !pageItem.isNew && (isManuallyEdited || isFromTranslate)) {
                            let dataPageItem = dataPage?.pageItems[itemIndex];
                            if (
                                currentVersion && currentVersion != dataItemMetaData?.editVersion && dataPageItem
                            ) {
                                const stateInnerText = this.getInnerTextFromHtml(pageItem.itemContent.htmlContent);
                                const dataInnerText = this.getInnerTextFromHtml(dataPageItem.itemContent?.htmlContent);
                                let conflictDataObject = this.getConflictedDataObject(
                                    stateIndex, 
                                    dataInnerText,
                                    translatedContent[langCode][stateInnerText],
                                    dataPageItem?.itemContent?.group || "",
                                    langCode,
                                    activityData,
                                    isExistLang,
                                    selectedToLanguages
                                );
                                if (isExistLang) {
                                    isExistLang.fields.push(conflictDataObject)
                                } else {
                                    conflictedData.push(conflictDataObject)
                                }
                                isExistLang = conflictedData.find(field => field.lang == langCode);
                            }
                        }
                    })
                }
            });
        }
        return conflictedData;
    }

    static getConflictedDataObject = (index, value, newValue, label, langCode, activity, isExistLang, selectedToLanguages) => {
        let fieldObj = {
            sectionName: `${S.getLocaleText("flashCardView.unit.singular")} ${index + 1}`,
            value,
            newValue,
            label: `${S.getLocaleText("flashCardView.unit.singular")} ${index + 1} ${label}`,
            approve: false
        }
        if (isExistLang) {
            return fieldObj;
        } else {
            let language = selectedToLanguages.find(lang => lang.value == langCode);
            return {
                lang: langCode,
                activityData: activity,
                language: language?.label || "",
                fields: [{...fieldObj}]
            }
        }
    }

    static findIsActivityManuallyEdited = (currentActivity, existActivity) => {
        const currentVersion = this.getCurrentEditVersionForFlashcard(currentActivity);
        if (currentVersion) {
            let isExplanationEdited = this.isPageExplanationTextEdited(currentActivity, existActivity);
            return isExplanationEdited || existActivity.flashcardPages.some(page => {
                if (!page.isNew) {
                    return page.pageItems.some(item => item?.itemMetaData?.editVersion != currentVersion)
                }
            })
        }
        return false;
    }

    static moveExistingPagesForFlashcard = (currentPages, oldPages, activity) => {
        oldPages.forEach((mirrorPage, mirrorIndex) => {
            let movedIndex = currentPages.findIndex(page => page.pageId == mirrorPage.pageId);
            if (movedIndex > -1) {
                activity.flashcardPages[mirrorIndex].pageSequence = movedIndex + 1
            }
        })
        return activity;
    }

    static getCurrentEditVersionForFlashcard = (currentActivity) => {  
        const metaData = currentActivity?.activityMetaData && JSON.parse(currentActivity.activityMetaData);
        return metaData?.editVersion || false;
    }

    static isPageExplanationTextEdited = (currentActivity, existActivity) => {
        let isModified = false;
        currentActivity?.flashcardPages?.forEach(currentPage => {
            let existPage = existActivity.flashcardPages.find(page => page.pageSequence == currentPage.pageSequence);
            if (existPage && currentPage?.pageMetaData?.questionConfig) {
                let currentExplanation = this.getInnerTextFromHtml(existPage?.pageMetaData?.questionConfig?.explanation);
                let oldExplanation = this.getInnerTextFromHtml(currentPage?.pageMetaData?.questionConfig?.explanation);
                if (currentExplanation != oldExplanation) {
                    isModified = true;
                }
            }
        })
        return isModified;
    }

    static findDeletedPagesForFlashCard = (oldActivity, currentActivity) => {
        let deletedIndex = [];
        oldActivity.flashcardPages.forEach((mirrorPage, mirrorIndex) => {
            let movedIndex = currentActivity.flashcardPages.findIndex(page => page.pageId == mirrorPage.pageId);
            if (movedIndex == -1) {
                deletedIndex.push(mirrorIndex);
            }
        })
        return deletedIndex;
    }

    static findDeletedPageItemIndexForFlashCard = (oldActivity, currentActivity, deletedPageIndex) => {
        let deletedItemIndex = {};
        oldActivity.flashcardPages.forEach(mirrorPage => {
            let pageMovedIndex = currentActivity.flashcardPages.findIndex(page => page.pageId == mirrorPage.pageId);
            if (pageMovedIndex > -1 && !deletedPageIndex.includes(pageMovedIndex)) {
                mirrorPage.pageItems.forEach((item, itemIndex) => {
                    let pageItemIndex = currentActivity.flashcardPages[pageMovedIndex].pageItems.findIndex(pageItem => pageItem.pageItemId == item.pageItemId);
                    if (pageItemIndex == -1) {
                        let itemIndexesList = deletedItemIndex[pageMovedIndex] || [];
                        itemIndexesList.push(itemIndex);
                        deletedItemIndex[pageMovedIndex] = itemIndexesList;
                    }
                })
            }
        });
        return deletedItemIndex;
    }  
    
    static deletePageItemFromExistingActivity = (activity, deleteItemIndex) => {
        const deletedItemIndex = Object.keys(deleteItemIndex).map(value => Number(value))
        activity.flashcardPages.forEach((page, pageIndex) => {
            if (deletedItemIndex.includes(pageIndex)) {
                const itemIndex = deletedItemIndex[pageIndex];
                if (itemIndex) {
                    activity.flashcardPages[pageIndex].pageItems = page.pageItems.filter((pageItem, pageItemIndex) => {
                        pageItem.isNew || !itemIndex.includes(pageItemIndex);  
                    })
                }
            }
        })
        return activity;
    }

    static getPromisesForDeletePages = (promiseList, deletePage, activity, deletedIndex) => {
        activity.flashcardPages.forEach((page, index) =>  {
            if (deletedIndex.includes(index) && !page.isNew) {
                promiseList.push(deletePage(activity, page.pageId, true));
            }
        });
        return promiseList;
    }

    static getPromiseForDeletePageItem = (promiseList, deletePageItem, activity, deletedItemIndex) => {
        const pageIndexes = Object.keys(deletedItemIndex).map(value => Number(value));
        activity.flashcardPages.forEach((page, index) =>  {
            if (pageIndexes.includes(index)) {
                const itemIndexes = deletedItemIndex[index];
                let idList = [];
                itemIndexes && page.pageItems.forEach((pageItem, pageItemIndex) => {
                    if (itemIndexes.includes(pageItemIndex)) {
                        idList.push(pageItem.pageItemId);
                    }
                    ((page.pageItems.length - 1) == pageItemIndex) && promiseList.push(deletePageItem(activity, page.pageId, idList, true))
                })
            }
        });
        return promiseList;
    }

    static deletePagesFromExistingActivity = (activity, deletedIndex, deletedItemIndexes) => {
        activity.flashcardPages = activity.flashcardPages.filter((page, index) => page.isNew || !deletedIndex.includes(index)).sort((a, b) => {
            return a.pageSequence - b.pageSequence;
        });
        return this.deletePageItemFromExistingActivity(activity, deletedItemIndexes);;
    }

    static changeTemplateInExistingActivity = (currentActivity, oldActivity, existingActivity) => {
        const deletedIndex = this.findDeletedPagesForFlashCard(oldActivity, currentActivity);
        let tempPages = [...currentActivity.flashcardPages];
        oldActivity.flashcardPages.forEach((oldPage, oldIndex) => {
            let isThere = currentActivity.flashcardPages.some(page => page.pageId == oldPage.pageId);
            !isThere && tempPages.splice(oldIndex, 0, null);
        })
        existingActivity.flashcardPages.forEach((existPage, existIndex) => {
            if (!deletedIndex.includes(existIndex)) {
                if (
                    existPage?.pageMetaData?.isQuizTemplate != tempPages[existIndex]?.pageMetaData?.isQuizTemplate || 
                    existPage?.pageMetaData?.templateId != tempPages[existIndex]?.pageMetaData?.templateId ||
                    existPage?.pageMetaData?.backgroundUrl != tempPages[existIndex]?.pageMetaData?.backgroundUrl
                ) {
                    existPage.pageMetaData = tempPages[existIndex]?.pageMetaData;
                }
            }
        })
    }

    static findIsTranslatedActivityExist = (activities, currentActivity) => {
        let activityId = false;
        activities.forEach(activity => {
            const metaData = JSON.parse(activity.metaInformation);
            if (metaData?.isTranslated && currentActivity.groupId == activity.groupId) {
                activityId = activity.activityId;
            }
        })
        return activityId;
    }

    static saveFromLangFlashActivity = (flashActivity) => {
        flashActivity.flashcardPages.forEach(page => {
            page?.pageItems.forEach(item => {
                item.itemContent = JSON.stringify(item.itemContent);
                item.itemMetaData = JSON.stringify(item.itemMetaData);
            })
        })
        return new Promise (resolve => {
            var saveOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/saveFlashCardActivity"),
                parameterString: JSON.stringify(flashActivity),
                callback: function (data) {
                    resolve()
                }
            });
            saveOperation.submitRequest();
        })
    }

    static changeApprovedConflictVersionInState = (currentActivity, approvedPages) => {
        const pageIds = Object.keys(approvedPages).map(value => Number(value)); 
        const currentVersion = this.getCurrentEditVersionForFlashcard(currentActivity);
        currentActivity.flashcardPages.forEach(page => {
            if (pageIds.includes(page?.pageId)) {
                const itemIds = approvedPages[page?.pageId];
                itemIds && page.pageItems.forEach(pageItem => {
                    if (itemIds.includes(pageItem.pageItemId)) {
                        pageItem.itemMetaData.editVersion = currentVersion
                    }
                })
            }
        })
        return currentActivity;
    }

    static deleteAndSaveCurrentActivity = (state, callBackFunc, deletePage, deletePageItem) => {
        const { flashActivityMirror, flashActivity } = state;
        let deletedPageId = [], deleteItemId = {};
        const pageIds = flashActivity.flashcardPages.map(page => page.pageId)
        flashActivityMirror.flashcardPages.forEach(mirrorPage => {
            if (!pageIds.includes(mirrorPage.pageId)) {
                deletedPageId.push(mirrorPage.pageId);
            } else {
                const page = flashActivity.flashcardPages.find(page => page.pageId == mirrorPage.pageId);
                let itemIds = page.pageItems.map(item => item.pageItemId);
                mirrorPage.pageItems.forEach(item => {
                    if (!itemIds.includes(item.pageItemId)) {
                        deleteItemId = {
                            ...deleteItemId,
                            [mirrorPage.pageId]: [...(deleteItemId[mirrorPage.pageId] || []), item.pageItemId]
                        }
                    }
                })
            }
        })
        const deletePageItemPromise = Object.keys(deleteItemId).map(id => deletePageItem(flashActivity, id, deleteItemId[id], true));
        const deletePagePromise = deletedPageId.map(id => deletePage(flashActivity, id, true)); 
        const deletePromises = deletePagePromise.concat(deletePageItemPromise);
        Promise.all(deletePromises).then(() => callBackFunc());
    }

    static getDeletedIndexForActivity = (currentActivity, oldActivity) => {
        const deletedIndex = this.findDeletedPagesForFlashCard(oldActivity, currentActivity);
        const deletedItemIndexes = this.findDeletedPageItemIndexForFlashCard(oldActivity, currentActivity, deletedIndex);
        const isAnyItemDeleted = deletedIndex.length > 0 || Object.keys(deletedItemIndexes).length > 0;
        return { deletedIndex, deletedItemIndexes, isAnyItemDeleted };
    }

    static constructSaveObjectForFlashActivity = (activityToCreate, state, props) => {
        var activityMetaData = '', theme = '', themeBackgroundColor = '', themeColor = '';
        const activityMeta = state.flashActivity?.activityMetaData && JSON.parse(state.flashActivity?.activityMetaData);
        const editVersion = activityMeta?.editVersion || state.editVersion;
        const isTranslated = activityMeta?.isTranslated || (activityToCreate ? true : false);
        if (state.setTheme || (state.themeBackgroundColor && state.themeColor)) {
            theme = state.setTheme;
            themeBackgroundColor = state.themeBackgroundColor;
            themeColor = state.themeColor;
        }
        activityMetaData = {
            theme: theme,
            themeBackgroundColor: themeBackgroundColor,
            themeColor: themeColor,
            previewLayout: state.previewLayout,
            editVersion,
            isTranslated
        }
        activityMetaData = JSON.stringify(activityMetaData);
        return {
            activityId: activityToCreate ? activityToCreate.activityId : props.activity.activityId,
            activityMetaData: activityMetaData,
            isValid: state.flashActivity.isFlashcardActivityValid(),
            flashcardPages: []
        };
    }

    static getSavePromiseFromCreateList = (createPromiseList, saveFlashActivity, resolve) => {
        let savePromiseList = [];
        if (createPromiseList?.length > 0) {
            Promise.all(createPromiseList).then(data => {
                for (let activityData of data) {
                    const [activity, langCode] = activityData;
                    savePromiseList.push(saveFlashActivity(true, activity, langCode, true));
                    if (savePromiseList.length == data.length) {
                        resolve(savePromiseList);
                    }
                }
            })
        } else {
            resolve(savePromiseList);
        }
    }

    static findActivityIsInSameStructure = (groupActivities, currentActivity, getTranslatedActivityData, resolve) => {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait")});
        const activityContent = groupActivities.find(activity => activity.activityId != currentActivity?.activityId && activity?.isValid);
        if (activityContent) {
            getTranslatedActivityData(activityContent).then(fetchedActivity => {
                Skilltron.app.AppHelper.hideLoadingMask();
                const isEmptyActivity = activityContent?.volume == 0 || (activityContent?.volume == 1 && !activityContent?.isValid);
                if (!isEmptyActivity) {
                    if (currentActivity?.flashcardPages?.length != fetchedActivity?.flashcardPages?.length) {
                        resolve([false, fetchedActivity]);
                    } else {
                        this.findPagesInSameStructure(currentActivity, fetchedActivity, resolve);
                    }
                } else {
                    resolve([true, null]);
                }
            })
        } else {
            resolve([true, null]);
        }
    }

    static findPagesInSameStructure = (currentActivity, existActivity, resolve) => {
        currentActivity.flashcardPages.forEach((currentPage, currentIndex) => {
            const existPage = existActivity.flashcardPages[currentIndex];
            if (currentPage.pageItems?.length != existPage?.pageItems?.length || currentPage?.pageMetaData?.templateId != existPage?.pageMetaData?.templateId) {
                resolve([false, existActivity]);
            }
            if (currentIndex == (currentActivity.flashcardPages?.length - 1)) {
                resolve([true, null]);
            }
        })
    }
    
}

export default TranslationApiHelper;
