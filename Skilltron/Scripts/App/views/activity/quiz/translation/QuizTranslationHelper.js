Utils.namespace("Skilltron.ui.quiz");

module.exports = Skilltron.ui.quiz.QuizTranslationHelper = (()=> {

    const _UPDATE_TYPE = {
        QUESTION: 1,
        OPTION: 2,
        EXPLANATION: 3,
        SECTION_NAME: 4,
        ADD_QUESTION: 5,
        ADD_OPTION: 6
    }

    const _richTextToText= (text) =>{
        const REGULAR_EXPRESSION_FOR_TAGS=/(<([^>]+)>)/ig;
        const REGULAR_EXPRESSION_FOR_INVALIDITEMS=/\r?\n|\r|&nbsp;/g;
        return text?.replace( REGULAR_EXPRESSION_FOR_TAGS, '')?.replace(REGULAR_EXPRESSION_FOR_INVALIDITEMS, '') || "";
    }

    const _getImgData = (data) =>{
        const REGULAR_EXPRESSION_FOR_INVALIDITEMS=/\r?\n|\r|&nbsp;/g;
        const REGULAR_EXPRESSION_FOR_IMG= /<\s*img[^>]+src\s*=\s*"?([^"\s]+)"?\s*[^>]+\/?>/g;
        data = data.replace(REGULAR_EXPRESSION_FOR_INVALIDITEMS,'');
        const IMG= REGULAR_EXPRESSION_FOR_IMG.exec(data);
        return IMG ? (' '+IMG[0]): '';
    }

    const _getImgSrc = (htmlStr) => {
        const div = document.createElement('div');
        div.innerHTML = htmlStr
        const img = div.querySelector('img')
        return img?.src
    }

    const _translateText = (text, translationObj) =>{
        const translatedText = translationObj[_richTextToText(text)];
        return translatedText || "";
    }

    const _getDefaultQuizQuestionEditObj = (optionCount, flag = new Date().valueOf()) =>{
        return ({
            question : flag,
            questionExplanation : flag,
            sectionName : flag,
            options : new Array(optionCount).fill(flag)
        });
    }

    const _getQuestionTextFields=(question, qno, addConfig= false)=> {
        let options=[];
        for(let i=1; i<=question.getOptionCount(); i++)
        {
            options.push({
                option: _richTextToText(question.getOptionText(i)),
                optionRichText: question.getOptionText(i),
                optionNo: i,
                optionId: question.getOptionId(i),
                imgSrc: _getImgSrc(question.getOptionText(i))
            })
        }
        return {
            question: _richTextToText(question.getQuestionText()),
            explanation: _richTextToText(question.getQuestionExplanation(question.getQuestionExplanationObject())),
            options: options,
            sectionName: _richTextToText(question.getSectionName()),
            sectionId: question.getSectionId(),
            questionNo: qno,
            questionId: question.questionId+'-'+ qno,
            questionImgSrc: _getImgSrc(question.getQuestionText()),
            explanationImgSrc: _getImgSrc(question.getQuestionExplanation(question.getQuestionExplanationObject())),
            ...(addConfig? {
                correctAnswers: [...question.getCorrectAnswers()],
                difficultyLevel: question.getDifficultyLevel()
            }:{})
        };
    }

    const _getQuizTextFields= (quizQuestions, addConfig= false)=>{
        return quizQuestions.map((question,qno)=> _getQuestionTextFields(question, (question.questionNo || qno+1) , addConfig));
    }

    const _getQuestionTextList = (question)=> {
        let textList = [
            _richTextToText(question.getQuestionText()),
            _richTextToText(question.getSectionName()),
            _richTextToText(question.getQuestionExplanation(question.getQuestionExplanationObject()))
        ];
        for(let i=1; i<=question.getOptionCount(); i++){
            textList.push(_richTextToText(question.getOptionText(i)))
        }
        return textList;
    }

    const _getTextListForTranslation = (quizQuestions) =>{
        let textList = [];
        textList = quizQuestions.map(question=> _getQuestionTextList(question)).reduce((pre,cur)=>pre.concat(cur),[]);
        textList = [...new Set(textList)].filter(text => text.trim());
        return textList;
    }

    const _constructNewActivities = (selectedLanguages,quizData,moduleId) =>{
        let activitiesToCreate = [];
        selectedLanguages.forEach((language)=>{
            let currentActivity = Object.assign({}, quizData);
            currentActivity = Utils.extend({
                moduleId: moduleId
            }, currentActivity);
            // To ensure its new activity
            currentActivity.volume = 0;
            currentActivity.mappingMetadata = JSON.stringify({
                contentLanguage: language,
                groupId: currentActivity.groupId,
                activityOrder: currentActivity.activityOrder
            });
            currentActivity.contentLanguage=language;
            activitiesToCreate.push(currentActivity);
        });
        return activitiesToCreate;
    }

    const _createActivitiesForTranslation = (selectedLanguages,quizData,moduleId,saveQuiz,onComplete) =>{
        const activitiesToCreate = _constructNewActivities(selectedLanguages,quizData,moduleId);
        const createActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/createActivities"),
            parameterString: JSON.stringify(activitiesToCreate),
            callback:  (data) => {
                const createdActivities = JSON.parse(data);
                let promiseList = [];
                promiseList = createdActivities.map(activity => new Promise(resolve=> saveQuiz(_,()=> resolve(activity.activityId),true,activity)));
                Promise.all(promiseList).then((activityIds)=>{
                    Skilltron.app.AppHelper.fire("corporateflow:onActivitySave");
                    onComplete(activityIds);
                })
            }
        });
        createActivityOperation.submitRequest();
    }

    const _findUpdatedFields = (oldQuestions, newQuestions, currentQuizQuestions, newVersion, map= {}) =>{
        let updatedFields = [],questionNumberMap = {};
        const questionNumberList = currentQuizQuestions.map(({sectionName})=> (questionNumberMap[sectionName] = (questionNumberMap[sectionName] || 0) + 1))
        newQuestions.forEach((newQuestion,index)=>{
            const isNew= (map[index]?.oldIndex === -1),oldIndex =map[index]? map[index].oldIndex : index;
            let oldQuestion = oldQuestions[oldIndex],defaultQuestion = currentQuizQuestions[index],curQuizEdit;
            curQuizEdit = currentQuizQuestions[index].quizQuestionMetadata.edit;
            if( isNew || _richTextToText(newQuestion.question) != _richTextToText(oldQuestion?.question) 
                    || newQuestion.questionImgSrc != oldQuestion?.questionImgSrc){
                updatedFields.push({
                    value: _richTextToText(newQuestion.question),
                    sectionName: newQuestion.sectionName,
                    sectionId: newQuestion.sectionId,
                    questionNo: newQuestion.questionNo,
                    label: "{0} {1} {2}".format(defaultQuestion.sectionName,S.getLocaleText("common.question"),questionNumberList[index]),
                    updateType: isNew? _UPDATE_TYPE.ADD_QUESTION : _UPDATE_TYPE.QUESTION,
                    version: curQuizEdit.question,
                    newVersion: newVersion,
                });
            }
            if( isNew || _richTextToText(newQuestion.explanation) != _richTextToText(oldQuestion?.explanation)
                    || newQuestion.explanationImgSrc != oldQuestion?.explanationImgSrc){
                updatedFields.push({
                    value: _richTextToText(newQuestion.explanation),
                    sectionName: newQuestion.sectionName,
                    sectionId: newQuestion.sectionId,
                    questionNo: newQuestion.questionNo,
                    label: "{0} {1} {2} {3}".format(defaultQuestion.sectionName,S.getLocaleText("common.question"),questionNumberList[index],S.getLocaleText("common.explanation")),
                    updateType: isNew? _UPDATE_TYPE.ADD_QUESTION : _UPDATE_TYPE.EXPLANATION,
                    version: curQuizEdit.questionExplanation,
                    newVersion: newVersion,
                });
            }
            if( isNew || newQuestion.sectionName != oldQuestion?.sectionName){
                updatedFields.push({
                    value: newQuestion.sectionName,
                    questionNo: newQuestion.questionNo,
                    label: "{0} {1} {2}".format(S.getLocaleText("common.question"),questionNumberList[index],defaultQuestion.sectionName),
                    updateType: isNew? _UPDATE_TYPE.ADD_QUESTION : _UPDATE_TYPE.SECTION_NAME,
                    version: curQuizEdit.sectionName,
                    newVersion: newVersion,
                });
            }
            newQuestion.options.forEach((newOption,optionIndex)=>{
                const isNewOption = isNew || (oldQuestion?.options[optionIndex]=== undefined) || (map[index]?.options && map[index]?.options[optionIndex] === -1);
                const oldOption = !isNewOption && oldQuestion.options[optionIndex];
                if( isNewOption || _richTextToText(newOption.option) !== _richTextToText(oldOption.option)
                        || newOption.imgSrc !== oldOption.imgSrc){
                    updatedFields.push({
                        sectionName:newQuestion.sectionName,
                        sectionId: newQuestion.sectionId,
                        questionNo:newQuestion.questionNo,
                        value:_richTextToText(newOption.option),
                        optionNo:newOption.optionNo,
                        label: "{0} {1} {2} {3} {4}".format(defaultQuestion.sectionName,S.getLocaleText("common.question"),questionNumberList[index],S.getLocaleText("common.option"),optionIndex+1),
                        updateType: isNew? _UPDATE_TYPE.ADD_QUESTION : (isNewOption? _UPDATE_TYPE.ADD_OPTION : _UPDATE_TYPE.OPTION),
                        version: curQuizEdit.options[optionIndex],
                        newVersion: newVersion,
                    });
                }
            })
        });
        return updatedFields;
    }

    const _findUpdatedFieldsByVersionInTranslate = (oldQuizQuestions, newQuizQuestions, currentQuizQuestions) =>{
        const newQuestions = _getQuizTextFields(newQuizQuestions);
        const oldQuestions = _getQuizTextFields(oldQuizQuestions);
        let updatedFields = [],questionNumberMap = {};
        const questionNumberList = currentQuizQuestions.map(({sectionName})=> (questionNumberMap[sectionName] = (questionNumberMap[sectionName] || 0) + 1))
        newQuestions.forEach((newQuestion,index)=>{
            let oldQuestion = oldQuestions[index],defaultQuestion = currentQuizQuestions[index],newQuizEdit,oldQuizEdit;
            if(!(currentQuizQuestions[index].quizQuestionMetadata?.edit)){
                let edit = _getDefaultQuizQuestionEditObj(currentQuizQuestions[index].options.length);
                let metaData = (currentQuizQuestions[index].quizQuestionMetadata ? currentQuizQuestions[index].quizQuestionMetadata.edit = edit : {edit : edit});
                currentQuizQuestions[index].quizQuestionMetadata = metaData;
            }
            if(!(oldQuizQuestions[index].quizQuestionMetadata?.edit)){
                let edit = _getDefaultQuizQuestionEditObj(oldQuizQuestions[index].options.length, true);
                let metaData = (oldQuizQuestions[index].quizQuestionMetadata ? oldQuizQuestions[index].quizQuestionMetadata.edit = edit : {edit : edit});
                oldQuizQuestions[index].quizQuestionMetadata = metaData;
            }
            newQuizEdit = currentQuizQuestions[index].quizQuestionMetadata.edit;
            oldQuizEdit = oldQuizQuestions[index].quizQuestionMetadata.edit;
            if(newQuizEdit.question !== oldQuizEdit.question){
                updatedFields.push({
                    newValue: _richTextToText(newQuestion.question)+_getImgData(newQuizQuestions[index].questionObject.question.itemText),
                    value: _richTextToText(oldQuestion.question)+_getImgData(oldQuizQuestions[index].questionObject.question.itemText),
                    sectionName: newQuestion.sectionName,
                    sectionId: newQuestion.sectionId,
                    questionNo: newQuestion.questionNo,
                    label: "{0} {1} {2}".format(defaultQuestion.sectionName ,S.getLocaleText("common.question"),questionNumberList[index]),
                    updateType: _UPDATE_TYPE.QUESTION,
                    edit: newQuizEdit.question,
                    approve: false,
                });
            }
            if(newQuizEdit.questionExplanation !== oldQuizEdit.questionExplanation){
                updatedFields.push({
                    newValue: _richTextToText(newQuestion.explanation)+_getImgData(newQuizQuestions[index].questionExplanationText),
                    value: _richTextToText(oldQuestion.explanation)+_getImgData(oldQuizQuestions[index].questionExplanationText),
                    sectionName: newQuestion.sectionName,
                    sectionId: newQuestion.sectionId,
                    questionNo: newQuestion.questionNo,
                    label: "{0} {1} {2} {3}".format(defaultQuestion.sectionName,S.getLocaleText("common.question"),questionNumberList[index],S.getLocaleText("common.explanation")),
                    updateType: _UPDATE_TYPE.EXPLANATION,
                    edit: newQuizEdit.questionExplanation,
                    approve: false,
                });
            }
            if(newQuizEdit.sectionName !== oldQuizEdit.sectionName){
                updatedFields.push({
                    newValue: newQuestion.sectionName,
                    value: oldQuestion.sectionName,
                    questionNo: newQuestion.questionNo,
                    label: "{0} {1} {2}".format(S.getLocaleText("common.question"),questionNumberList[index],defaultQuestion.sectionName),
                    updateType: _UPDATE_TYPE.SECTION_NAME,
                    edit: newQuizEdit.sectionName,
                    approve:  false,
                });
            }
            newQuestion.options.forEach((newOption,optionIndex)=>{
                let oldOption = oldQuestion.options[optionIndex];
                if(newQuizEdit.options[optionIndex] !== oldQuizEdit.options[optionIndex]){
                    updatedFields.push({
                        sectionName:newQuestion.sectionName,
                        sectionId: newQuestion.sectionId,
                        questionNo:newQuestion.questionNo,
                        newValue:_richTextToText(newOption.option)+_getImgData(newQuizQuestions[index].questionObject.options[optionIndex].itemText),
                        value:_richTextToText(oldOption.option)+_getImgData(oldQuizQuestions[index].questionObject.options[optionIndex].itemText),
                        optionNo:newOption.optionNo,
                        label: "{0} {1} {2} {3} {4}".format(defaultQuestion.sectionName,S.getLocaleText("common.question"),questionNumberList[index],S.getLocaleText("common.option"),optionIndex+1),
                        updateType: _UPDATE_TYPE.OPTION,
                        edit: newQuizEdit.options[optionIndex],
                        approve: false,
                    });
                }
            })
        });
        return updatedFields;
    }

    const _findUpdatedFieldsByVersionInSave = (oldQuizQuestions, newQuizQuestions, currentQuizQuestions, updatedTextFields) =>{
        const newQuestions = _getQuizTextFields(newQuizQuestions);
        const oldQuestions = _getQuizTextFields(oldQuizQuestions);
        let updatedFields = [],questionNumberMap = {};
        const questionNumberList = currentQuizQuestions.map(({sectionName})=> (questionNumberMap[sectionName] = (questionNumberMap[sectionName] || 0) + 1))
        updatedTextFields.forEach(field=>{
            const oldQuestionEdit = oldQuizQuestions[field.questionNo - 1].quizQuestionMetadata.edit,defaultQuestion = currentQuizQuestions[field.questionNo - 1]
            switch(field.updateType){
                case _UPDATE_TYPE.QUESTION:
                    updatedFields.push({
                        newValue: _richTextToText(newQuestions[field.questionNo - 1].question)+_getImgData(newQuizQuestions[field.questionNo - 1].questionObject.question.itemText),
                        value: _richTextToText(oldQuestions[field.questionNo - 1].question)+_getImgData(oldQuizQuestions[field.questionNo - 1].questionObject.question.itemText),
                        sectionName: defaultQuestion.sectionName,
                        sectionId: defaultQuestion.sectionId,
                        questionNo: field.questionNo,
                        label: "{0} {1} {2}".format(defaultQuestion.sectionName ,S.getLocaleText("common.question"),questionNumberList[field.questionNo - 1]),
                        updateType: _UPDATE_TYPE.QUESTION,
                        edit: field.newVersion,
                        approve: field.version === oldQuestionEdit.question
                    });
                    break;
                case _UPDATE_TYPE.EXPLANATION:
                    updatedFields.push({
                        newValue: _richTextToText(newQuestions[field.questionNo - 1].explanation)+_getImgData(newQuizQuestions[field.questionNo - 1].questionExplanationText),
                        value: _richTextToText(oldQuestions[field.questionNo - 1].explanation)+_getImgData(oldQuizQuestions[field.questionNo - 1].questionExplanationText),
                        sectionName: defaultQuestion.sectionName,
                        sectionId: defaultQuestion.sectionId,
                        questionNo: field.questionNo,
                        label: "{0} {1} {2} {3}".format(defaultQuestion.sectionName,S.getLocaleText("common.question"),questionNumberList[field.questionNo - 1],S.getLocaleText("common.explanation")),
                        updateType: _UPDATE_TYPE.EXPLANATION,
                        edit: field.newVersion,
                        approve: field.version === oldQuestionEdit.questionExplanation
                    });
                    break;
                case _UPDATE_TYPE.SECTION_NAME:
                    updatedFields.push({
                        newValue: newQuestions[field.questionNo - 1].sectionName,
                        value: oldQuestions[field.questionNo - 1].sectionName,
                        questionNo: field.questionNo,
                        label: "{0} {1} {2}".format(S.getLocaleText("common.question"),questionNumberList[field.questionNo - 1],defaultQuestion.sectionName),
                        updateType: _UPDATE_TYPE.SECTION_NAME,
                        edit: field.newVersion,
                        approve:  field.version === oldQuestionEdit.sectionName
                    });
                    break;
                case _UPDATE_TYPE.OPTION:
                    updatedFields.push({
                        newValue:_richTextToText(newQuestions[field.questionNo - 1].options[field.optionNo - 1].option)+_getImgData(newQuizQuestions[field.questionNo - 1].questionObject.options[field.optionNo - 1].itemText),
                        value:_richTextToText(oldQuestions[field.questionNo - 1].options[field.optionNo - 1].option)+_getImgData(oldQuizQuestions[field.questionNo - 1].questionObject.options[field.optionNo - 1].itemText),
                        sectionName: defaultQuestion.sectionName,
                        sectionId: defaultQuestion.sectionId,
                        questionNo: field.questionNo,
                        optionNo: field.optionNo,
                        label: "{0} {1} {2} {3} {4}".format(defaultQuestion.sectionName,S.getLocaleText("common.question"),questionNumberList[field.questionNo - 1],S.getLocaleText("common.option"), field.optionNo),
                        updateType: _UPDATE_TYPE.OPTION,
                        edit: field.newVersion,
                        approve: field.version === oldQuestionEdit.options[field.optionNo - 1]
                    });
                    break;
            }
        });
        return updatedFields;
    }

    const _onQuestionOverwritten = (updatedFields,user,onComplete) =>{
        let promiseList = [];
        updatedFields.forEach(item =>{
            item.fields.forEach(field =>{
                if(field.approve){
                    let quizQuestion = item.quizViewData.quizQuestions[field.questionNo - 1];
                    let edit = quizQuestion.quizQuestionMetadata.edit;
                    switch(field.updateType){
                        case _UPDATE_TYPE.QUESTION:
                            quizQuestion.questionObject.question.itemText = field.newValue;
                            edit.question = field.edit;
                            break;
                        case _UPDATE_TYPE.OPTION:
                            quizQuestion.questionObject.options[field.optionNo - 1].itemText = field.newValue;
                            edit.options[field.optionNo - 1] = field.edit;
                            break;
                        case _UPDATE_TYPE.EXPLANATION:
                            quizQuestion.questionExplanationText = field.newValue;
                            edit.questionExplanation = field.edit;
                            break;
                        case _UPDATE_TYPE.SECTION_NAME:
                            quizQuestion.sectionName = field.newValue;
                            edit.sectionName = field.edit;
                            break;
                    }
                }
            });
            item.quizViewData.user = user;
            promiseList.push(new Promise((resolve) => 
                Skilltron.ui.quiz.QuizDataHelper.saveQuiz(item.quizViewData.activityId, item.quizViewData,resolve)
                ));
        });
        Promise.all(promiseList).then(() =>onComplete());
    }

    const _translateQuiz= (selectedLanguages, saveQuiz, updateState, props, quizQuestions, translatedQuizIds) =>{
        let langForNewActitivities = [],promiseList = [];
        selectedLanguages.forEach(language => {
            let activityIndex = props.activities.findIndex(item => item.groupId == props.quizData.groupId && item.contentLanguage == language)
            if(activityIndex === -1){   // Create New Activity
                langForNewActitivities.push(language);
            }
            else if(props.activities[activityIndex].volume === 0){   // Update Empty Activity
                promiseList.push(new Promise((resolve) => saveQuiz(_,()=> resolve([props.activities[activityIndex].activityId]),true,props.activities[activityIndex])));
            }
        });
        if(langForNewActitivities.length > 0){
            promiseList.push(new Promise(resolve=>{
                _createActivitiesForTranslation(langForNewActitivities,props.quizData,props.moduleId,saveQuiz,resolve);
            }));
        }
        Promise.all(promiseList).then((activityIds)=>{
            let ids = activityIds.reduce((previousValue, currentValue)=> (
                    previousValue.concat(currentValue)
                ),[]).concat(translatedQuizIds);
            updateState({
                selectedLanguages:[],
                translatedText: null,
                updatedFields:[],
                updatedTextFields: [],
                quizQuestionsMirror: _getQuizTextFields(quizQuestions),
                translatedQuizIds: ids,
                version: new Date().valueOf()
            },() => {
                if(!selectedLanguages.includes(props.quizData.contentLanguage)){
                    saveQuiz(_,()=>Skilltron.app.AppHelper.hideLoadingMask(),false,_,true);
                }
            })
        })
    }

    const _createContentItem= (text)=> {
        return new Heuristix.model.quiz.QuizQuestionContentItem({
                    itemText: text
                }); 
    }

    const _createQuestionForTranslate = (q, translatedText) => {
        let newOps = [];
        q.questionObject.options.forEach(option => {
            newOps.push(_createContentItem(_translateText(option.itemText,translatedText)+_getImgData(option.itemText)));
        });
        const questionText = _translateText(q.questionObject.question.itemText,translatedText)+_getImgData(q.questionObject.question.itemText);
        const explanation = _translateText(q.getQuestionExplanation(q.getQuestionExplanationObject()),translatedText)+_getImgData(q.getQuestionExplanation(q.getQuestionExplanationObject()));
        const newQuizQuestion  = new Skilltron.model.quiz.QuizQuestion(
                new Heuristix.model.quiz.MultipleChoiceQuestion({
                    question: _createContentItem(questionText),
                    options: newOps,
                    correctAnswer:q.correctAnswer,
                    z_correctAnswers:q.getCorrectAnswers()
                }),
                q.getDifficultyLevel(),
                _translateText(q.sectionName,translatedText),
                explanation,
                q.questionNo,
                q.getQuizQuestionMetadata(),
                q.sectionId);
        return newQuizQuestion;
    }

    const _createQuizForTranslate = (data, translatedText) =>{
        let newQuizQuestions =[];
        data.quizQuestions.forEach((q)=>{
            newQuizQuestions.push(_createQuestionForTranslate(q, translatedText));
        });
        
        newQuizQuestions.forEach((question,i) => question.setQuestionNo(i + 1));
        newData ={
            quizSettings : data.quizSettings,
            quizStatus : data.viewStatus,
            user : data.user,
            questionCount : data.quizQuestions.length,
            quizQuestions : newQuizQuestions,
            isRevealed : data.isRevealed,
            isQuizValid : data.isQuizValid,
            isMandatory : data.isMandatory,
            isPublished : data.isPublished,
            viewStatus : data.viewStatus
        }
        return newData;
    }

    const _createQuestionWithTranslatedText = (quizViewData,translatedText,quizQuestions) =>{
        let newQuizQuestions = [];
        quizViewData.quizQuestions.forEach((q,i)=>{
            let newOps = [];
            const questionText = _translateText(quizQuestions[i].questionObject.question.itemText, translatedText);
            const questionImg = _getImgData(quizQuestions[i].questionObject.question.itemText);
            const explanationText = _translateText(quizQuestions[i].getQuestionExplanation(quizQuestions[i].getQuestionExplanationObject()), translatedText);
            const explanationImg = _getImgData(quizQuestions[i].getQuestionExplanation(quizQuestions[i].getQuestionExplanationObject()));
            const getOptionText = (opIndex) => _translateText(quizQuestions[i].questionObject.options[opIndex].itemText, translatedText);
            const getOptionImg = (opIndex) => _getImgData(quizQuestions[i].questionObject.options[opIndex].itemText);
            q.questionObject.options.forEach((option,opIndex)=> {
                newOps.push(_createContentItem(getOptionText(opIndex) + getOptionImg(opIndex)))
            })
            let newQuizQuestion  = new Skilltron.model.quiz.QuizQuestion(
                    new Heuristix.model.quiz.MultipleChoiceQuestion({
                        question: _createContentItem(questionText + questionImg),
                        options: newOps,
                        correctAnswer:q.correctAnswer,
                        z_correctAnswers:q.getCorrectAnswers()
                    }),
                    q.getDifficultyLevel(),
                    _translateText(quizQuestions[i].sectionName, translatedText),
                    explanationText + explanationImg,
                    q.questionNo);
                newQuizQuestions.push(newQuizQuestion);
        });
        return newQuizQuestions;
    }

    const _findUpdatedAndOverWrittenFields = (Quizzes, quizQuestions, updatedTextFields, translatedText) =>{
        let updatedFields = [],overWrittenFields = [];
        Quizzes.forEach(quizViewData=>{
            let lang = quizViewData.contentLanguage,fields= [];
            let newquizQuestions= _createQuestionWithTranslatedText(quizViewData,translatedText[lang],quizQuestions);
            if(updatedTextFields.length > 0){ //For Save
                fields = _findUpdatedFieldsByVersionInSave(quizViewData.quizQuestions,newquizQuestions,quizQuestions, updatedTextFields)
            }
            else{  //For Translation
                fields = _findUpdatedFieldsByVersionInTranslate(quizViewData.quizQuestions,newquizQuestions,quizQuestions)
            }
            if(fields.length){
                let fieldsOverWritten = fields.filter(({approve}) => !approve);
                let fieldIndexMap = fields.map(({approve},index) => approve ? null : index).filter(field => field != null);
                if(fieldsOverWritten.length > 0){
                    overWrittenFields.push({
                        lang : lang,
                        language : Skilltron.app.AppHelper.getLanguageOptions().find(language=>language.lang === lang).display,
                        fields : fieldsOverWritten,
                        indexMap : updatedFields.length,
                        fieldIndexMap : fieldIndexMap
                    })
                }
                updatedFields.push({
                    lang : lang,
                    language : Skilltron.app.AppHelper.getLanguageOptions().find(language=>language.lang === lang).display,
                    quizViewData : quizViewData,
                    fields : fields
                }) 
            }
        });
        return {updatedFields, overWrittenFields};
    }

    const _getTranslatedQuizzes = (quizId, activities, user, callBack)=> {
        const activity = activities.find(({activityId})=> activityId === quizId);
        const currentGroupActivityIds = activities.filter(({activityId, groupId, volume})=> groupId === activity.groupId && activityId != quizId && volume != 0).map(({activityId})=> activityId);
        let promiseForGet = [];
        currentGroupActivityIds.forEach(activityId=> {
            promiseForGet.push(new Promise(resolve => Skilltron.ui.quiz.QuizDataHelper.retrieveQuiz(activityId, user.userName,resolve)));
        });
        Promise.all(promiseForGet).then(quizzes=> {
            let result = quizzes.filter((quiz)=> 
                            quiz.quizSettings?.getDefaultQuizLanguage() === activity.contentLanguage
                         ).map(({activityId})=> activityId);
            callBack(result);
        })
    }

    const _deleteTranslatedQuizzes = (activitiesToDelete, callBack)=> {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("quizView.deleteQuizInProgress")});
        let promiseForDelete = [];
        activitiesToDelete.forEach(activityId=>{
            promiseForDelete.push(new Promise(resolve=> {
                const deleteOpertion = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/delete/{0}".format(activityId)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: ()=> resolve(activityId)
                });
                deleteOpertion.submitRequest();
            }));
        });
        Promise.all(promiseForDelete).then(activityIds=> callBack(activityIds));
    }

    const _updateDefaultLangugeForTranslatedQuizzes = (defaultLanguage, user, activitiesIdsToupdate, callBack)=> {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("quizView.deleteQuizInProgress")});
        let promiseForUpdate = [];
        activitiesIdsToupdate.forEach(activityId=> {
            promiseForUpdate.push(new Promise(resolve => Skilltron.ui.quiz.QuizDataHelper.retrieveQuiz(activityId, user.userName,(quizData)=>{
                quizData.quizSettings.setDefaultQuizLanguage(defaultLanguage);
                quizData.user= user;
                quizData.isValid = true;
                Skilltron.ui.quiz.QuizDataHelper.saveQuiz(quizData.activityId, quizData,resolve);
            })));
        });
        
        Promise.all(promiseForUpdate).then(callBack);
    }

    const _defaultLanguageSelectorHeader = (modalTitle, alertMessage, onModalClose) => {
        return <div className="progress-popup-header">
            <div>
                <p className={"alert"}>{alertMessage}</p>
                <p>{modalTitle}</p>
            </div>
            <AppButton 
                buttonCls={"progress-popup-close"}
                buttonIconCls={"corp-close-icon"}
                isNewIcon={true}
                clickHandler={onModalClose}
            />
        </div>
    }

    const _anyChangesInAnswers=(oldAnswers, newAnswers)=> {
        return oldAnswers.length != newAnswers.length || oldAnswers.some(ans=> !newAnswers.includes(ans));
    }

    const _anyChangesInQuestionConfig= (oldQuestion, newQuestion)=> {
        return oldQuestion.difficultyLevel != newQuestion.difficultyLevel
                || _anyChangesInAnswers(oldQuestion.correctAnswers,newQuestion.correctAnswers)
    }

    const _isEdited= (fieldMap,oldQuiz, newQuiz)=> {
        return (oldQuiz.length != newQuiz.length) 
                    || Object.values(fieldMap)
                        .some(q=> (q.oldIndex != q.newIndex //check for question add,move,delete
                            || (q.options 
                                && ((Object.values(q.options).some(op=> op.oldIndex != op.newIndex))  // check for options add,delete
                                        || oldQuiz[q.oldIndex].options.length != newQuiz[q.newIndex].options.length
                                        || _anyChangesInQuestionConfig(oldQuiz[q.oldIndex], newQuiz[q.newIndex]) //check for correctanswers.difficultyLevel change
                                ))
                        ));
    }

    const _findEditedFieldsForOptions = (options, oldQuiz, newQuiz)=> {
        return (oldQuiz.options.length != newQuiz.options.length
                || Object.values(options)
                    .some(op=> op.newIndex != op.oldIndex))
                && Object.values(options)
                    .reduce((pre, {newIndex, oldIndex})=>(
                        pre[newIndex]= oldIndex,
                        pre
                    ),
                {});
    }

    const _findEditedFieldsForQuestion = (fieldMap, oldQuiz, newQuiz)=> {
        return Object.values(fieldMap)
                    .sort((a,b)=> a.newIndex - b.newIndex)
                    .reduce((pre, {newIndex, oldIndex, options})=>(
                        pre[newIndex]= {
                            oldIndex,
                            ...(oldIndex === -1 ?{}:{
                                options: _findEditedFieldsForOptions(options,oldQuiz[oldIndex], newQuiz[newIndex]),
                                configChange: _anyChangesInQuestionConfig(oldQuiz[oldIndex], newQuiz[newIndex])
                            })
                        },pre
                    ),
                {});
    }

    const _findEditedFields = (oldQuiz, newQuiz, flag= false)=> {
        if(flag){
            return false;
        }
        const oldIndex= -1;
        let fieldMap= newQuiz.reduce((pre, q, newIndex)=> (
                pre[q.questionId]= {
                    newIndex,
                    oldIndex,
                    options:q.options.reduce((pre, {optionId}, newIndex)=> (
                        pre[optionId]= {
                            newIndex,
                            oldIndex
                        },pre
                    ),{})
                }, pre),
            {});
        fieldMap = oldQuiz.reduce((pre, q, oldIndex)=> (
            pre[q.questionId] && (pre[q.questionId]= {
                newIndex: pre[q.questionId].newIndex,
                oldIndex,
                options: q.options.reduce((pre, {optionId}, oldIndex)=> (
                        pre[optionId] && (pre[optionId].oldIndex = oldIndex),
                        pre
                    ),pre[q.questionId].options)
                }),pre
            ),fieldMap);
        return _isEdited(fieldMap, oldQuiz, newQuiz)
                    && _findEditedFieldsForQuestion(fieldMap, oldQuiz, newQuiz)
   }

   const _updateEditedChanges= (quizzes, quizQuestions, fieldsMap, translatedText, user) => {
        const newQuizzes = quizzes.map((quiz)=> {
            const newQuestions = quizQuestions.map((q,i)=>{
                const map = fieldsMap[i];
                const content = translatedText && translatedText[quiz.contentLanguage];
                if(map.oldIndex === -1){
                    return _createQuestionForTranslate(q, content);
                }
                const newQuestion = quiz.quizQuestions[map.oldIndex];
                const oldQuestion = quizQuestions[i];
                if(map.options){
                    const newOptions = Object.keys(map.options).map(key=>{
                        if(map.options[key] === -1){
                            return _createContentItem(content[_richTextToText(oldQuestion.getOptionText(+key+1))])
                        }
                        return newQuestion.getOption(+key+1);
                    });
                    newQuestion.setOptions(newOptions);
                }
                if(map.configChange){
                    newQuestion.setDifficultyLevel(oldQuestion.getDifficultyLevel());
                    newQuestion.setCorrectAnswers(oldQuestion.getCorrectAnswers())
                }
                newQuestion.setQuestionNo(i+1);
                return newQuestion;
            })
            quiz.quizQuestions = newQuestions;
            quiz.user = user;
            quiz.isValid = true;
            Skilltron.ui.quiz.QuizDataHelper.saveQuiz(quiz.activityId, quiz);
            return quiz;
        });
        return newQuizzes;
   }

    const _findEditedQuizFields = (quizQuestions, quizQuestionsMirror, version)=> {
        const currentQuiz = _getQuizTextFields(quizQuestions, true);
        const fieldMap = _findEditedFields(quizQuestionsMirror,currentQuiz, true);
        const updatedTextFields = _findUpdatedFields(quizQuestionsMirror, currentQuiz, quizQuestions, version, fieldMap);
        if(fieldMap){
            quizQuestions.forEach((q,i) => {
                if(fieldMap[i].oldIndex !== -1 && fieldMap[i].options){
                    let metaData = Object.assign({}, q.getQuizQuestionMetadata());
                    Object.keys(fieldMap[i].options).forEach((key)=> {
                        const optionOldIndex = fieldMap[i].options[key];
                        if(optionOldIndex === -1){
                            metaData.edit.options[+key]= version;
                        }
                    });
                    q.setQuizQuestionMetadata(metaData);
                }
            })
        }
        return [fieldMap,updatedTextFields];
    }

    const _createEmptyQuizForMulitilingual = (props, updateState, defaultFunc) => {
        const sameGroupId = props.activities.find(({activityId})=> activityId === props.quizId).groupId;
        const activity = props.activities.find((({activityId, groupId})=> groupId === sameGroupId && activityId != props.quizId));
        if(activity){
            const defaultName = "Section ";
            let sectionNo = 0;
            let curSectionName = ''
            Skilltron.ui.quiz.QuizDataHelper.retrieveQuiz(activity.activityId, props.user.userName, (quizDataView)=>{
                const quizQuestions = quizDataView.quizQuestions.map((q)=>{
                    let newOps = [];
                    for(let i=0; i<q.getOptionCount(); i++){
                        newOps.push(_createContentItem(''))
                    }
                    if(q.getSectionName() != curSectionName){
                        curSectionName = q.getSectionName();
                        sectionNo++;
                    }
                    return (new Skilltron.model.quiz.QuizQuestion(
                            new Heuristix.model.quiz.MultipleChoiceQuestion({
                                question: _createContentItem(''),
                                options: newOps,
                                correctAnswer:q.correctAnswer,
                                z_correctAnswers:q.getCorrectAnswers()
                            }),
                            q.getDifficultyLevel(),
                            defaultName+sectionNo,
                            '',
                            q.questionNo,
                            _getDefaultQuizQuestionEditObj(q.getOptionCount()),
                            q.sectionId));
                });
                updateState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    viewStatus: Skilltron.ui.quiz.QuizViewStates.DRAFT,
                    currentQuestionNumber: 1,
                    quizQuestions: quizQuestions,
                    quizSettings: quizDataView.quizSettings,
                    currentSectionName: quizQuestions[0].getSectionName(),
                    toDisplayNewSectionPopup: false,
                    newSectionTitle: ""
                })
            })
        }else{
            defaultFunc();
        }
    }

    return {
        UPDATE_TYPE: _UPDATE_TYPE,
        richTextToText: _richTextToText,
        getImgData: _getImgData,
        getDefaultQuizQuestionEditObj: _getDefaultQuizQuestionEditObj,
        getQuizTextFields: _getQuizTextFields,
        getTextListForTranslation: _getTextListForTranslation,
        createQuizForTranslate: _createQuizForTranslate,
        createQuestionWithTranslatedText: _createQuestionWithTranslatedText,
        findUpdatedFields: _findUpdatedFields,
        findUpdatedAndOverWrittenFields: _findUpdatedAndOverWrittenFields,
        onQuestionOverwritten: _onQuestionOverwritten,
        translateQuiz: _translateQuiz,
        getTranslatedQuizzes: _getTranslatedQuizzes,
        deleteTranslatedQuizzes: _deleteTranslatedQuizzes,
        updateDefaultLangugeForTranslatedQuizzes: _updateDefaultLangugeForTranslatedQuizzes,
        defaultLanguageSelectorHeader: _defaultLanguageSelectorHeader,
        updateEditedChanges: _updateEditedChanges,
        findEditedQuizFields: _findEditedQuizFields,
        createEmptyQuizForMulitilingual: _createEmptyQuizForMulitilingual
    }
})();